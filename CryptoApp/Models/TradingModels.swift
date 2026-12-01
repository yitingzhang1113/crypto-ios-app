//
//  TradingModels.swift
//  CryptoApp
//
//  UIKit/Core Data-free value types for paper trading. All money and quantity
//  math uses `Decimal` to avoid binary floating-point rounding on currency.
//

import Foundation

enum OrderSide: String, Equatable {
    case buy
    case sell

    var displayName: String { self == .buy ? "Buy" : "Sell" }
}

/// A price captured at a moment in time. Orders are filled against this, and a
/// stale quote is rejected (see TradingRepository.maxQuoteAge).
struct TradeQuote: Equatable {
    let coinID: String
    let name: String
    let symbol: String
    let image: String
    let price: Decimal
    let capturedAt: Date
}

/// A submission intent. `clientOrderID` is stable across retries of the *same*
/// order so a double submit is idempotent.
struct OrderRequest {
    let clientOrderID: String
    let coinID: String
    let side: OrderSide
    let quantity: Decimal
    let quote: TradeQuote
}

struct OrderResult: Equatable {
    let clientOrderID: String
    let coinID: String
    let side: OrderSide
    let quantity: Decimal
    let price: Decimal
    let amount: Decimal
    let filledAt: Date
    let cashBalance: Decimal
}

enum TradeError: Error, Equatable {
    case invalidQuantity
    case insufficientFunds(required: Decimal, available: Decimal)
    case insufficientHoldings(requested: Decimal, held: Decimal)
    case quoteExpired
    case persistenceFailed

    var message: String {
        switch self {
        case .invalidQuantity:
            return "Enter a quantity greater than zero."
        case let .insufficientFunds(required, available):
            return "Not enough cash. Need \(Formatting.currency(required)), have \(Formatting.currency(available))."
        case let .insufficientHoldings(requested, held):
            return "Not enough holdings. Tried to sell \(Formatting.amount(requested)), hold \(Formatting.amount(held))."
        case .quoteExpired:
            return "Quote expired — reopen the coin for a fresh price."
        case .persistenceFailed:
            return "Couldn't save the order. No changes were made."
        }
    }
}

struct PaperAccountData: Equatable {
    let cashBalance: Decimal
}

struct PositionData: Equatable {
    let coinID: String
    let quantity: Decimal
    let averageCost: Decimal
}

struct OrderHistoryItem: Equatable {
    let clientOrderID: String
    let coinID: String
    let side: OrderSide
    let quantity: Decimal
    let price: Decimal
    let amount: Decimal
    let status: String
    let createdAt: Date
}

/// Shared number formatting for money and quantities.
enum Formatting {
    static func currency(_ value: Decimal) -> String {
        let number = NSDecimalNumber(decimal: value)
        return currencyFormatter.string(from: number) ?? "$0.00"
    }

    static func amount(_ value: Decimal) -> String {
        let number = NSDecimalNumber(decimal: value)
        return amountFormatter.string(from: number) ?? "0"
    }

    static func signedCurrency(_ value: Decimal) -> String {
        let prefix = value > 0 ? "+" : ""
        return prefix + currency(value)
    }

    private static let currencyFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter
    }()

    private static let amountFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 8
        return formatter
    }()
}
