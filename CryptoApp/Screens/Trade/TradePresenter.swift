//
//  TradePresenter.swift
//  CryptoApp
//
//  Turns form input into validated view state and runs the submit. Holds a
//  `clientOrderID` that is stable for the current intent (regenerated when the
//  side or quantity changes) so a double-tap of Confirm is idempotent while a
//  genuinely new order gets a fresh id.
//

import Foundation

final class TradePresenter: TradePresenterInput {

    private weak var view: TradeView?
    private let interactor: TradeInteractorInput
    private let router: TradeRouting
    private let quote: TradeQuote

    private var side: OrderSide
    private var quantity: Decimal?
    private var clientOrderID = UUID().uuidString

    init(view: TradeView, interactor: TradeInteractorInput, router: TradeRouting,
         quote: TradeQuote, side: OrderSide) {
        self.view = view
        self.interactor = interactor
        self.router = router
        self.quote = quote
        self.side = side
    }

    func viewDidLoad() {
        render()
    }

    func didChangeSide(_ side: OrderSide) {
        self.side = side
        clientOrderID = UUID().uuidString
        render()
    }

    func didChangeQuantity(_ text: String?) {
        quantity = Self.parseQuantity(text)
        clientOrderID = UUID().uuidString
        render()
    }

    func didTapConfirm() {
        guard let quantity = quantity, quantity > 0 else {
            view?.showError(TradeError.invalidQuantity.message)
            return
        }
        let request = OrderRequest(clientOrderID: clientOrderID,
                                   coinID: quote.coinID,
                                   side: side,
                                   quantity: quantity,
                                   quote: quote)
        switch interactor.submit(request) {
        case let .success(result):
            view?.showSuccess(result)
        case let .failure(error):
            view?.showError(error.message)
        }
    }

    func didAcknowledgeSuccess() {
        router.finish()
    }

    // MARK: - View state

    private func render() {
        let price = quote.price
        let amount = (quantity ?? 0) * price

        let availabilityText: String
        switch side {
        case .buy:
            availabilityText = "Cash available: \(Formatting.currency(interactor.availableCash()))"
        case .sell:
            availabilityText = "Holdings: \(Formatting.amount(interactor.holdings(for: quote.coinID))) \(quote.symbol.uppercased())"
        }

        let validation = validationMessage(amount: amount)
        let state = TradeViewState(
            coinTitle: "\(quote.name) (\(quote.symbol.uppercased()))",
            priceText: "Price \(Formatting.currency(price))",
            side: side,
            estimateText: "Estimated \(side.displayName.lowercased()) total: \(Formatting.currency(amount))",
            availabilityText: availabilityText,
            validationMessage: validation,
            confirmEnabled: validation == nil
        )
        view?.render(state)
    }

    private func validationMessage(amount: Decimal) -> String? {
        guard let quantity = quantity, quantity > 0 else {
            return "Enter a quantity greater than zero."
        }
        switch side {
        case .buy:
            let cash = interactor.availableCash()
            if amount > cash {
                return TradeError.insufficientFunds(required: amount, available: cash).message
            }
        case .sell:
            let held = interactor.holdings(for: quote.coinID)
            if quantity > held {
                return TradeError.insufficientHoldings(requested: quantity, held: held).message
            }
        }
        return nil
    }

    private static func parseQuantity(_ text: String?) -> Decimal? {
        guard let text = text?.trimmingCharacters(in: .whitespaces), !text.isEmpty else { return nil }
        return Decimal(string: text, locale: .current)
    }
}
