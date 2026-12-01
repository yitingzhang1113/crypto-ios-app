//
//  WatchlistRepository.swift
//  CryptoApp
//
//  The single owner of all watchlist + snapshot persistence. View controllers
//  and presenters talk to this type and never touch Core Data directly.
//
//  * Writes run on a private background context.
//  * Reads that feed the UI run on the main `viewContext`.
//  * `watchedCoinIDs` is a reactive set of saved coin IDs so the star state in
//    the markets list, the detail screen, and the watchlist all stay in sync.
//

import Foundation
import CoreData
import RxSwift
import RxCocoa

final class WatchlistRepository {

    static let shared = WatchlistRepository()

    private let stack: CoreDataStack

    /// Current set of watched coin IDs. Replayed to new subscribers, updated on
    /// the main queue after every mutation.
    let watchedCoinIDs: BehaviorRelay<Set<String>>

    /// Fires after any persisted change (add / remove / reorder / cache).
    private let changesRelay = PublishRelay<Void>()
    var changes: Observable<Void> { changesRelay.asObservable() }

    init(stack: CoreDataStack = .shared) {
        self.stack = stack
        watchedCoinIDs = BehaviorRelay(value: WatchlistRepository.fetchWatchedIDs(in: stack.viewContext))
    }

    // MARK: - Queries (main context)

    func isWatched(_ coinID: String) -> Bool {
        watchedCoinIDs.value.contains(coinID)
    }

    /// Watchlist entries sorted by the user's saved order.
    func entries() -> [WatchlistEntry] {
        let request = NSFetchRequest<WatchlistItem>(entityName: "WatchlistItem")
        request.sortDescriptors = [NSSortDescriptor(key: "sortOrder", ascending: true)]
        let items = (try? stack.viewContext.fetch(request)) ?? []
        return items.map {
            WatchlistEntry(coinID: $0.coinID, addedAt: $0.addedAt, sortOrder: Int($0.sortOrder))
        }
    }

    /// Cached snapshots keyed by coin ID.
    func snapshots() -> [String: QuoteSnapshotData] {
        let request = NSFetchRequest<QuoteSnapshot>(entityName: "QuoteSnapshot")
        let items = (try? stack.viewContext.fetch(request)) ?? []
        var result: [String: QuoteSnapshotData] = [:]
        for item in items {
            result[item.coinID] = QuoteSnapshotData(coinID: item.coinID,
                                                    name: item.name,
                                                    symbol: item.symbol,
                                                    image: item.image,
                                                    price: item.price,
                                                    change24h: item.change24h,
                                                    fetchedAt: item.fetchedAt)
        }
        return result
    }

    // MARK: - Mutations (background context)

    func toggle(coinID: String) {
        if isWatched(coinID) {
            remove(coinID: coinID)
        } else {
            add(coinID: coinID)
        }
    }

    func add(coinID: String) {
        performWrite { context in
            // Guard against duplicates even under rapid repeated taps. The
            // model's uniqueness constraint is the second line of defence.
            if WatchlistRepository.item(for: coinID, in: context) != nil { return }
            let item = NSEntityDescription.insertNewObject(forEntityName: "WatchlistItem", into: context) as! WatchlistItem
            item.coinID = coinID
            item.addedAt = Date()
            item.sortOrder = WatchlistRepository.nextSortOrder(in: context)
        }
    }

    func remove(coinID: String) {
        performWrite { context in
            if let item = WatchlistRepository.item(for: coinID, in: context) {
                context.delete(item)
            }
        }
    }

    /// Persist a new ordering. `coinIDs` is the full list top-to-bottom.
    func reorder(coinIDs: [String]) {
        performWrite { context in
            for (index, coinID) in coinIDs.enumerated() {
                WatchlistRepository.item(for: coinID, in: context)?.sortOrder = Int64(index)
            }
        }
    }

    /// Upsert the latest quote for a coin. Safe to call for any coin; the
    /// watchlist only reads snapshots for coins it actually tracks.
    func cacheSnapshot(_ data: QuoteSnapshotData) {
        performWrite { context in
            let request = NSFetchRequest<QuoteSnapshot>(entityName: "QuoteSnapshot")
            request.predicate = NSPredicate(format: "coinID == %@", data.coinID)
            request.fetchLimit = 1
            let snapshot = (try? context.fetch(request))?.first
                ?? (NSEntityDescription.insertNewObject(forEntityName: "QuoteSnapshot", into: context) as! QuoteSnapshot)
            snapshot.coinID = data.coinID
            snapshot.name = data.name
            snapshot.symbol = data.symbol
            snapshot.image = data.image
            snapshot.price = data.price
            snapshot.change24h = data.change24h
            snapshot.fetchedAt = data.fetchedAt
        }
    }

    // MARK: - Helpers

    private func performWrite(_ block: @escaping (NSManagedObjectContext) -> Void) {
        let context = stack.newBackgroundContext()
        context.perform { [weak self] in
            block(context)
            if context.hasChanges {
                do {
                    try context.save()
                } catch {
                    assertionFailure("Watchlist write failed: \(error)")
                    context.rollback()
                    return
                }
            }
            // Re-read from the (now merged) view context on the main queue and
            // publish the refreshed state.
            DispatchQueue.main.async {
                guard let self = self else { return }
                self.watchedCoinIDs.accept(WatchlistRepository.fetchWatchedIDs(in: self.stack.viewContext))
                self.changesRelay.accept(())
            }
        }
    }

    private static func item(for coinID: String, in context: NSManagedObjectContext) -> WatchlistItem? {
        let request = NSFetchRequest<WatchlistItem>(entityName: "WatchlistItem")
        request.predicate = NSPredicate(format: "coinID == %@", coinID)
        request.fetchLimit = 1
        return (try? context.fetch(request))?.first
    }

    private static func nextSortOrder(in context: NSManagedObjectContext) -> Int64 {
        let request = NSFetchRequest<WatchlistItem>(entityName: "WatchlistItem")
        request.sortDescriptors = [NSSortDescriptor(key: "sortOrder", ascending: false)]
        request.fetchLimit = 1
        let maxOrder = (try? context.fetch(request))?.first?.sortOrder ?? -1
        return maxOrder + 1
    }

    private static func fetchWatchedIDs(in context: NSManagedObjectContext) -> Set<String> {
        let request = NSFetchRequest<WatchlistItem>(entityName: "WatchlistItem")
        let items = (try? context.fetch(request)) ?? []
        return Set(items.map { $0.coinID })
    }
}
