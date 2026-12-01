//
//  TradeContracts.swift
//  CryptoApp
//
//  VIPER boundaries + view state for the paper-trading module. UIKit-free.
//

import Foundation

protocol TradeInteractorInput: AnyObject {
    func availableCash() -> Decimal
    func holdings(for coinID: String) -> Decimal
    func submit(_ request: OrderRequest) -> Result<OrderResult, TradeError>
}

protocol TradePresenterInput: AnyObject {
    func viewDidLoad()
    func didChangeSide(_ side: OrderSide)
    func didChangeQuantity(_ text: String?)
    func didTapConfirm()
    func didAcknowledgeSuccess()
}

protocol TradeView: AnyObject {
    func render(_ state: TradeViewState)
    func showSuccess(_ result: OrderResult)
    func showError(_ message: String)
}

protocol TradeRouting: AnyObject {
    func finish()
}

struct TradeViewState: Equatable {
    let coinTitle: String
    let priceText: String
    let side: OrderSide
    let estimateText: String
    let availabilityText: String
    let validationMessage: String?
    let confirmEnabled: Bool
}
