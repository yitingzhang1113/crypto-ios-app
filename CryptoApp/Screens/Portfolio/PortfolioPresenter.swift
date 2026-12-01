//
//  PortfolioPresenter.swift
//  CryptoApp
//
//  Formats portfolio data into view state and refreshes whenever an order
//  fills or the screen reappears.
//

import Foundation
import RxSwift

final class PortfolioPresenter: PortfolioPresenterInput {

    private weak var view: PortfolioView?
    private let interactor: PortfolioInteractorInput
    private let disposeBag = DisposeBag()

    private let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter
    }()

    init(view: PortfolioView, interactor: PortfolioInteractorInput) {
        self.view = view
        self.interactor = interactor
    }

    func viewDidLoad() {
        render()
        interactor.changes
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] in self?.render() })
            .disposed(by: disposeBag)
    }

    func viewWillAppear() {
        render()
    }

    private func render() {
        let summary = interactor.summary()
        let summaryState = PortfolioSummaryViewState(
            equityText: Formatting.currency(summary.totalEquity),
            cashText: Formatting.currency(summary.cash),
            holdingsText: Formatting.currency(summary.holdingsValue),
            plText: Formatting.signedCurrency(summary.unrealizedPL),
            plPositive: summary.unrealizedPL >= 0
        )

        let positions = interactor.positionRows().map { position in
            PortfolioPositionViewState(
                title: position.symbol,
                detailText: "\(Formatting.amount(position.quantity)) @ avg \(Formatting.currency(position.averageCost))",
                valueText: Formatting.currency(position.marketValue),
                plText: Formatting.signedCurrency(position.unrealizedPL),
                plPositive: position.unrealizedPL >= 0
            )
        }

        let orders = interactor.orderRows().map { order in
            PortfolioOrderViewState(
                title: "\(order.side.displayName) \(order.coinID.uppercased())",
                subtitle: "\(Formatting.amount(order.quantity)) @ \(Formatting.currency(order.price))",
                amountText: Formatting.currency(order.amount),
                dateText: dateFormatter.string(from: order.createdAt),
                isBuy: order.side == .buy
            )
        }

        view?.render(PortfolioViewState(summary: summaryState, positions: positions, orders: orders))
    }
}
