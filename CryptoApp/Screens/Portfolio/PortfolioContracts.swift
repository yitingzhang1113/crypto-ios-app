//
//  PortfolioContracts.swift
//  CryptoApp
//
//  Derived domain types + view states + boundaries for the Portfolio module.
//  (View / Interactor / Presenter — no router; the screen has no outbound
//  navigation yet.)
//

import Foundation
import RxSwift

// MARK: - Derived domain types

struct PortfolioSummaryData: Equatable {
    let cash: Decimal
    let holdingsValue: Decimal
    let totalEquity: Decimal
    let unrealizedPL: Decimal
}

struct PortfolioPositionData: Equatable {
    let coinID: String
    let symbol: String
    let quantity: Decimal
    let averageCost: Decimal
    let lastPrice: Decimal
    let marketValue: Decimal
    let unrealizedPL: Decimal
}

// MARK: - View state

struct PortfolioSummaryViewState: Equatable {
    let equityText: String
    let cashText: String
    let holdingsText: String
    let plText: String
    let plPositive: Bool
}

struct PortfolioPositionViewState: Equatable {
    let title: String
    let detailText: String
    let valueText: String
    let plText: String
    let plPositive: Bool
}

struct PortfolioOrderViewState: Equatable {
    let title: String
    let subtitle: String
    let amountText: String
    let dateText: String
    let isBuy: Bool
}

struct PortfolioViewState: Equatable {
    let summary: PortfolioSummaryViewState
    let positions: [PortfolioPositionViewState]
    let orders: [PortfolioOrderViewState]
}

// MARK: - Boundaries

protocol PortfolioInteractorInput: AnyObject {
    var changes: Observable<Void> { get }
    func summary() -> PortfolioSummaryData
    func positionRows() -> [PortfolioPositionData]
    func orderRows() -> [OrderHistoryItem]
}

protocol PortfolioPresenterInput: AnyObject {
    func viewDidLoad()
    func viewWillAppear()
}

protocol PortfolioView: AnyObject {
    func render(_ state: PortfolioViewState)
}
