//
//  WatchlistRouter.swift
//  CryptoApp
//
//  Navigation out of the Watchlist module. Builds a CryptoPresentation from the
//  cached snapshot so the existing detail screen can be reused. (Sparkline is
//  empty until the self-drawn chart + chart cache land in a later milestone.)
//

import Foundation
import UIKit

final class WatchlistRouter: WatchlistRouting {

    weak var viewController: UIViewController?

    func openDetail(for item: WatchlistDisplayItem) {
        let snapshot = item.snapshot
        let presentation = CryptoPresentation(
            id: item.entry.coinID,
            symbol: snapshot?.symbol ?? item.entry.coinID,
            name: snapshot?.name ?? item.entry.coinID.capitalized,
            image: snapshot?.image ?? "",
            currentPrice: snapshot?.price ?? 0,
            lastUpdate: "",
            priceChange: snapshot?.change24h ?? 0,
            price: []
        )
        let detailVC = CryptoCoinsListDetailVC()
        detailVC.setupUI(item: presentation)
        viewController?.navigationController?.pushViewController(detailVC, animated: true)
    }
}
