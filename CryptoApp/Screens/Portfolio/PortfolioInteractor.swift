//
//  PortfolioInteractor.swift
//  CryptoApp
//
//  Business calculations for the portfolio: joins holdings with the latest
//  cached price (QuoteSnapshot) to compute market value and unrealized P/L.
//  Coins without a cached price fall back to average cost (zero P/L).
//

import Foundation
import RxSwift

final class PortfolioInteractor: PortfolioInteractorInput {

    private let trading: TradingRepository
    private let watchlist: WatchlistRepository

    init(trading: TradingRepository = .shared, watchlist: WatchlistRepository = .shared) {
        self.trading = trading
        self.watchlist = watchlist
    }

    var changes: Observable<Void> { trading.changes }

    func summary() -> PortfolioSummaryData {
        let cash = trading.account().cashBalance
        let rows = positionRows()
        let holdingsValue = rows.reduce(Decimal(0)) { $0 + $1.marketValue }
        let unrealizedPL = rows.reduce(Decimal(0)) { $0 + $1.unrealizedPL }
        return PortfolioSummaryData(cash: cash,
                                    holdingsValue: holdingsValue,
                                    totalEquity: cash + holdingsValue,
                                    unrealizedPL: unrealizedPL)
    }

    func positionRows() -> [PortfolioPositionData] {
        let snapshots = watchlist.snapshots()
        return trading.positions().map { position in
            let snapshot = snapshots[position.coinID]
            let lastPrice = snapshot.map { Decimal($0.price) } ?? position.averageCost
            let marketValue = position.quantity * lastPrice
            let costBasis = position.quantity * position.averageCost
            let symbol = snapshot?.symbol?.uppercased() ?? position.coinID.uppercased()
            return PortfolioPositionData(coinID: position.coinID,
                                         symbol: symbol,
                                         quantity: position.quantity,
                                         averageCost: position.averageCost,
                                         lastPrice: lastPrice,
                                         marketValue: marketValue,
                                         unrealizedPL: marketValue - costBasis)
        }
    }

    func orderRows() -> [OrderHistoryItem] {
        trading.orders()
    }
}
