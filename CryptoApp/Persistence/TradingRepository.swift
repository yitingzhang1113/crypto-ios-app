//
//  TradingRepository.swift
//  CryptoApp
//
//  Owns all paper-trading persistence. A single dedicated background context
//  serializes every write, so an order either fully applies (cash + position +
//  order row) or not at all — on any failure the context is rolled back.
//
//  Guarantees the plan calls for:
//   * Decimal money/quantity math (no binary FP rounding).
//   * Idempotency: a resubmitted clientOrderID returns the existing result.
//   * Guards: insufficient funds / holdings / stale quote block the fill.
//   * Atomicity: one save per order; rollback leaves balances untouched.
//

import Foundation
import CoreData
import RxSwift
import RxCocoa

final class TradingRepository {

    static let shared = TradingRepository()

    private let stack: CoreDataStack
    private let tradingContext: NSManagedObjectContext

    private let startingCash = Decimal(100_000)
    /// Orders filled against a quote older than this are rejected.
    private let maxQuoteAge: TimeInterval = 60

    /// Fires on the main queue after any successful order so the portfolio
    /// can refresh.
    private let changesRelay = PublishRelay<Void>()
    var changes: Observable<Void> { changesRelay.asObservable() }

    init(stack: CoreDataStack = .shared) {
        self.stack = stack
        tradingContext = stack.newBackgroundContext()
        seedAccountIfNeeded()
    }

    // MARK: - Reads (main context)

    func account() -> PaperAccountData {
        let context = stack.viewContext
        let balance = Self.fetchAccount(in: context)?.cashBalance.decimalValue ?? startingCash
        return PaperAccountData(cashBalance: balance)
    }

    func positions() -> [PositionData] {
        let request = NSFetchRequest<Position>(entityName: "Position")
        request.sortDescriptors = [NSSortDescriptor(key: "coinID", ascending: true)]
        let positions = (try? stack.viewContext.fetch(request)) ?? []
        return positions.compactMap { position in
            let quantity = position.quantity.decimalValue
            guard quantity > 0 else { return nil }
            return PositionData(coinID: position.coinID,
                                quantity: quantity,
                                averageCost: position.averageCost.decimalValue)
        }
    }

    func position(for coinID: String) -> PositionData? {
        positions().first { $0.coinID == coinID }
    }

    func orders() -> [OrderHistoryItem] {
        let request = NSFetchRequest<PaperOrder>(entityName: "PaperOrder")
        request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: false)]
        let orders = (try? stack.viewContext.fetch(request)) ?? []
        return orders.map(Self.historyItem)
    }

    // MARK: - Write (dedicated serial context)

    func submitOrder(_ request: OrderRequest) -> Result<OrderResult, TradeError> {
        var outcome: Result<OrderResult, TradeError>!
        tradingContext.performAndWait {
            outcome = self.performSubmit(request, in: self.tradingContext)
        }
        if case .success = outcome {
            DispatchQueue.main.async { [weak self] in self?.changesRelay.accept(()) }
        }
        return outcome
    }

    private func performSubmit(_ request: OrderRequest,
                               in context: NSManagedObjectContext) -> Result<OrderResult, TradeError> {
        guard request.quantity > 0 else { return .failure(.invalidQuantity) }

        // Idempotency — a resubmitted order returns the stored result unchanged.
        if let existing = Self.fetchOrder(clientOrderID: request.clientOrderID, in: context) {
            let balance = Self.fetchOrCreateAccount(in: context, startingCash: startingCash).cashBalance.decimalValue
            return .success(Self.result(from: existing, cashBalance: balance))
        }

        // Stale-quote guard (before any mutation).
        if Date().timeIntervalSince(request.quote.capturedAt) > maxQuoteAge {
            return .failure(.quoteExpired)
        }

        let price = request.quote.price
        let amount = request.quantity * price
        let account = Self.fetchOrCreateAccount(in: context, startingCash: startingCash)
        let cash = account.cashBalance.decimalValue

        switch request.side {
        case .buy:
            guard cash >= amount else {
                return .failure(.insufficientFunds(required: amount, available: cash))
            }
            account.cashBalance = NSDecimalNumber(decimal: cash - amount)
            applyBuy(coinID: request.coinID, quantity: request.quantity, amount: amount, in: context)

        case .sell:
            let existing = Self.fetchPosition(coinID: request.coinID, in: context)
            let held = existing?.quantity.decimalValue ?? 0
            guard let position = existing, held >= request.quantity else {
                return .failure(.insufficientHoldings(requested: request.quantity, held: held))
            }
            account.cashBalance = NSDecimalNumber(decimal: cash + amount)
            let remaining = held - request.quantity
            if remaining == 0 {
                context.delete(position)
            } else {
                position.quantity = NSDecimalNumber(decimal: remaining)
            }
        }

        let order = NSEntityDescription.insertNewObject(forEntityName: "PaperOrder", into: context) as! PaperOrder
        order.clientOrderID = request.clientOrderID
        order.coinID = request.coinID
        order.side = request.side.rawValue
        order.quantity = NSDecimalNumber(decimal: request.quantity)
        order.price = NSDecimalNumber(decimal: price)
        order.amount = NSDecimalNumber(decimal: amount)
        order.status = "filled"
        order.createdAt = Date()

        do {
            try context.save()
        } catch {
            context.rollback()
            return .failure(.persistenceFailed)
        }

        return .success(Self.result(from: order, cashBalance: account.cashBalance.decimalValue))
    }

    private func applyBuy(coinID: String, quantity: Decimal, amount: Decimal, in context: NSManagedObjectContext) {
        let position = Self.fetchPosition(coinID: coinID, in: context)
            ?? (NSEntityDescription.insertNewObject(forEntityName: "Position", into: context) as! Position)
        position.coinID = coinID

        let oldQuantity = position.quantity.decimalValue
        let oldCostBasis = oldQuantity * position.averageCost.decimalValue
        let newQuantity = oldQuantity + quantity
        let newAverageCost = newQuantity > 0 ? (oldCostBasis + amount) / newQuantity : 0

        position.quantity = NSDecimalNumber(decimal: newQuantity)
        position.averageCost = NSDecimalNumber(decimal: newAverageCost)
    }

    // MARK: - Seeding / fetch helpers

    private func seedAccountIfNeeded() {
        tradingContext.performAndWait {
            guard Self.fetchAccount(in: tradingContext) == nil else { return }
            let account = NSEntityDescription.insertNewObject(forEntityName: "PaperAccount", into: tradingContext) as! PaperAccount
            account.accountID = "default"
            account.cashBalance = NSDecimalNumber(decimal: startingCash)
            try? tradingContext.save()
        }
    }

    private static func fetchAccount(in context: NSManagedObjectContext) -> PaperAccount? {
        let request = NSFetchRequest<PaperAccount>(entityName: "PaperAccount")
        request.predicate = NSPredicate(format: "accountID == %@", "default")
        request.fetchLimit = 1
        return (try? context.fetch(request))?.first
    }

    private static func fetchOrCreateAccount(in context: NSManagedObjectContext, startingCash: Decimal) -> PaperAccount {
        if let account = fetchAccount(in: context) { return account }
        let account = NSEntityDescription.insertNewObject(forEntityName: "PaperAccount", into: context) as! PaperAccount
        account.accountID = "default"
        account.cashBalance = NSDecimalNumber(decimal: startingCash)
        return account
    }

    private static func fetchPosition(coinID: String, in context: NSManagedObjectContext) -> Position? {
        let request = NSFetchRequest<Position>(entityName: "Position")
        request.predicate = NSPredicate(format: "coinID == %@", coinID)
        request.fetchLimit = 1
        return (try? context.fetch(request))?.first
    }

    private static func fetchOrder(clientOrderID: String, in context: NSManagedObjectContext) -> PaperOrder? {
        let request = NSFetchRequest<PaperOrder>(entityName: "PaperOrder")
        request.predicate = NSPredicate(format: "clientOrderID == %@", clientOrderID)
        request.fetchLimit = 1
        return (try? context.fetch(request))?.first
    }

    private static func result(from order: PaperOrder, cashBalance: Decimal) -> OrderResult {
        OrderResult(clientOrderID: order.clientOrderID,
                    coinID: order.coinID,
                    side: OrderSide(rawValue: order.side) ?? .buy,
                    quantity: order.quantity.decimalValue,
                    price: order.price.decimalValue,
                    amount: order.amount.decimalValue,
                    filledAt: order.createdAt,
                    cashBalance: cashBalance)
    }

    private static func historyItem(from order: PaperOrder) -> OrderHistoryItem {
        OrderHistoryItem(clientOrderID: order.clientOrderID,
                         coinID: order.coinID,
                         side: OrderSide(rawValue: order.side) ?? .buy,
                         quantity: order.quantity.decimalValue,
                         price: order.price.decimalValue,
                         amount: order.amount.decimalValue,
                         status: order.status,
                         createdAt: order.createdAt)
    }
}
