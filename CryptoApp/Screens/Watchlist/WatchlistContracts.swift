//
//  WatchlistContracts.swift
//  CryptoApp
//
//  Domain value types and the VIPER module protocols for the Watchlist feature.
//  Nothing here imports UIKit or Core Data — these are the UI-agnostic business
//  models and the boundaries between View / Presenter / Interactor / Router.
//

import Foundation
import RxSwift

// MARK: - Domain entities

/// A saved coin, ordered by the user. Plain value type copied out of Core Data.
struct WatchlistEntry: Equatable {
    let coinID: String
    let addedAt: Date
    let sortOrder: Int
}

/// Last known quote for a coin, used for offline / cold-start display.
struct QuoteSnapshotData: Equatable {
    let coinID: String
    let name: String?
    let symbol: String?
    let image: String?
    let price: Double
    let change24h: Double
    let fetchedAt: Date
}

/// A watchlist row joined with its cached quote (if any).
struct WatchlistDisplayItem: Equatable {
    let entry: WatchlistEntry
    let snapshot: QuoteSnapshotData?
}

// MARK: - View state

/// Fully-resolved row the view renders — no formatting logic left in the cell.
struct WatchlistRowViewState: Equatable {
    let coinID: String
    let title: String
    let symbol: String
    let image: String
    let priceText: String
    let changeText: String
    let isUp: Bool
    let isFlat: Bool
}

enum WatchlistViewState: Equatable {
    case loading
    case empty
    case loaded(rows: [WatchlistRowViewState], updatedText: String?)
}

// MARK: - VIPER boundaries

/// Interactor → owns business operations and exposes change notifications.
protocol WatchlistInteractorInput: AnyObject {
    /// Emits whenever the persisted watchlist or its cached quotes change.
    var changes: Observable<Void> { get }
    func loadItems() -> [WatchlistDisplayItem]
    func remove(coinID: String)
    func reorder(coinIDs: [String])
    /// Most recent `fetchedAt` across the watched coins' snapshots.
    func lastUpdated() -> Date?
}

/// Presenter → receives view intents, pushes view state back out.
protocol WatchlistPresenterInput: AnyObject {
    func viewDidLoad()
    func didTapRemove(coinID: String)
    func didMoveRow(coinIDs: [String])
    func didSelect(coinID: String)
}

/// View → rendered by the presenter.
protocol WatchlistView: AnyObject {
    func render(_ state: WatchlistViewState)
}

/// Router → navigation out of the module.
protocol WatchlistRouting: AnyObject {
    func openDetail(for item: WatchlistDisplayItem)
}
