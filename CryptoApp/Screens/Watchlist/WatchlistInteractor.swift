//
//  WatchlistInteractor.swift
//  CryptoApp
//
//  Business layer for the Watchlist module. Delegates persistence to
//  WatchlistRepository and joins entries with their cached quotes. Knows
//  nothing about UIKit or formatting.
//

import Foundation
import RxSwift

final class WatchlistInteractor: WatchlistInteractorInput {

    private let repository: WatchlistRepository

    init(repository: WatchlistRepository = .shared) {
        self.repository = repository
    }

    var changes: Observable<Void> { repository.changes }

    func loadItems() -> [WatchlistDisplayItem] {
        let snapshots = repository.snapshots()
        return repository.entries().map { entry in
            WatchlistDisplayItem(entry: entry, snapshot: snapshots[entry.coinID])
        }
    }

    func remove(coinID: String) {
        repository.remove(coinID: coinID)
    }

    func reorder(coinIDs: [String]) {
        repository.reorder(coinIDs: coinIDs)
    }

    func lastUpdated() -> Date? {
        let watched = repository.entries().map { $0.coinID }
        let snapshots = repository.snapshots()
        return watched.compactMap { snapshots[$0]?.fetchedAt }.max()
    }
}
