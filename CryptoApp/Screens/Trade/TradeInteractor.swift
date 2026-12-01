//
//  TradeInteractor.swift
//  CryptoApp
//
//  Business layer for paper trading. Delegates the atomic order to
//  TradingRepository, and on a fill caches a quote snapshot so the Portfolio
//  has a last price for the coin (without clobbering an existing 24h change).
//

import Foundation

final class TradeInteractor: TradeInteractorInput {

    private let trading: TradingRepository
    private let watchlist: WatchlistRepository

    init(trading: TradingRepository = .shared, watchlist: WatchlistRepository = .shared) {
        self.trading = trading
        self.watchlist = watchlist
    }

    func availableCash() -> Decimal {
        trading.account().cashBalance
    }

    func holdings(for coinID: String) -> Decimal {
        trading.position(for: coinID)?.quantity ?? 0
    }

    func submit(_ request: OrderRequest) -> Result<OrderResult, TradeError> {
        let result = trading.submitOrder(request)
        if case .success = result {
            cachePrice(from: request.quote)
        }
        return result
    }

    private func cachePrice(from quote: TradeQuote) {
        // Preserve an existing 24h change if the coin is already tracked.
        let existingChange = watchlist.snapshots()[quote.coinID]?.change24h ?? 0
        let price = NSDecimalNumber(decimal: quote.price).doubleValue
        watchlist.cacheSnapshot(
            QuoteSnapshotData(coinID: quote.coinID,
                              name: quote.name,
                              symbol: quote.symbol,
                              image: quote.image,
                              price: price,
                              change24h: existingChange,
                              fetchedAt: Date())
        )
    }
}
