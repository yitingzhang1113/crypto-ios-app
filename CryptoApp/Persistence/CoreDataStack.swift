//
//  CoreDataStack.swift
//  CryptoApp
//
//  Core Data stack for CryptoTrack. The model is built programmatically so the
//  project doesn't need a compiled `.xcdatamodeld` bundle wired into the build
//  phase — the entities and their uniqueness constraints live entirely in code.
//
//  Threading contract (mirrors Apple's guidance):
//   * `viewContext` is the main-queue context used for reads that feed the UI.
//   * `newBackgroundContext()` returns a private-queue context used for writes.
//   * Objects never cross context boundaries — callers pass `coinID`s or plain
//     Swift value types between contexts, never `NSManagedObject`s.
//

import Foundation
import CoreData

final class CoreDataStack {

    static let shared = CoreDataStack()

    let container: NSPersistentContainer

    init(inMemory: Bool = false) {
        let model = CoreDataStack.makeModel()
        container = NSPersistentContainer(name: "CryptoTrack", managedObjectModel: model)

        if inMemory {
            container.persistentStoreDescriptions.first?.url = URL(fileURLWithPath: "/dev/null")
        }

        container.loadPersistentStores { _, error in
            if let error = error {
                assertionFailure("Core Data store failed to load: \(error)")
            }
        }

        // Background saves are merged into the view context automatically so UI
        // reads see the latest data. Last-writer-wins resolves the rare race
        // where the same record is edited on two contexts.
        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    var viewContext: NSManagedObjectContext { container.viewContext }

    func newBackgroundContext() -> NSManagedObjectContext {
        let context = container.newBackgroundContext()
        context.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        return context
    }

    // MARK: - Programmatic model

    private static func makeModel() -> NSManagedObjectModel {
        let model = NSManagedObjectModel()

        // WatchlistItem — the user's saved coins, with persisted ordering.
        let watchlist = NSEntityDescription()
        watchlist.name = "WatchlistItem"
        watchlist.managedObjectClassName = NSStringFromClass(WatchlistItem.self)
        let wCoinID = attribute("coinID", .stringAttributeType)
        let wAddedAt = attribute("addedAt", .dateAttributeType)
        let wSortOrder = attribute("sortOrder", .integer64AttributeType, defaultValue: 0)
        watchlist.properties = [wCoinID, wAddedAt, wSortOrder]
        // One row per coin — repeated "add" can never create duplicates.
        watchlist.uniquenessConstraints = [[wCoinID]]

        // QuoteSnapshot — last known quote per coin for offline / cold-start display.
        let snapshot = NSEntityDescription()
        snapshot.name = "QuoteSnapshot"
        snapshot.managedObjectClassName = NSStringFromClass(QuoteSnapshot.self)
        let sCoinID = attribute("coinID", .stringAttributeType)
        let sName = attribute("name", .stringAttributeType, optional: true)
        let sSymbol = attribute("symbol", .stringAttributeType, optional: true)
        let sImage = attribute("image", .stringAttributeType, optional: true)
        let sPrice = attribute("price", .doubleAttributeType, defaultValue: 0)
        let sChange = attribute("change24h", .doubleAttributeType, defaultValue: 0)
        let sFetchedAt = attribute("fetchedAt", .dateAttributeType)
        snapshot.properties = [sCoinID, sName, sSymbol, sImage, sPrice, sChange, sFetchedAt]
        snapshot.uniquenessConstraints = [[sCoinID]]

        // ChartCache — cached chart point series keyed by coin + time interval.
        let chart = NSEntityDescription()
        chart.name = "ChartCache"
        chart.managedObjectClassName = NSStringFromClass(ChartCache.self)
        let cCoinID = attribute("coinID", .stringAttributeType)
        let cInterval = attribute("interval", .stringAttributeType)
        let cPointsData = attribute("pointsData", .binaryDataAttributeType, optional: true)
        let cFetchedAt = attribute("fetchedAt", .dateAttributeType)
        chart.properties = [cCoinID, cInterval, cPointsData, cFetchedAt]
        chart.uniquenessConstraints = [[cCoinID, cInterval]]

        // PaperAccount — single simulated cash account.
        let account = NSEntityDescription()
        account.name = "PaperAccount"
        account.managedObjectClassName = NSStringFromClass(PaperAccount.self)
        let aAccountID = attribute("accountID", .stringAttributeType)
        let aCash = attribute("cashBalance", .decimalAttributeType, defaultValue: NSDecimalNumber.zero)
        account.properties = [aAccountID, aCash]
        account.uniquenessConstraints = [[aAccountID]]

        // Position — one holding per coin.
        let position = NSEntityDescription()
        position.name = "Position"
        position.managedObjectClassName = NSStringFromClass(Position.self)
        let pCoinID = attribute("coinID", .stringAttributeType)
        let pQuantity = attribute("quantity", .decimalAttributeType, defaultValue: NSDecimalNumber.zero)
        let pAverageCost = attribute("averageCost", .decimalAttributeType, defaultValue: NSDecimalNumber.zero)
        position.properties = [pCoinID, pQuantity, pAverageCost]
        position.uniquenessConstraints = [[pCoinID]]

        // PaperOrder — filled simulated orders, unique by clientOrderID.
        let order = NSEntityDescription()
        order.name = "PaperOrder"
        order.managedObjectClassName = NSStringFromClass(PaperOrder.self)
        let oClientID = attribute("clientOrderID", .stringAttributeType)
        let oCoinID = attribute("coinID", .stringAttributeType)
        let oSide = attribute("side", .stringAttributeType)
        let oQuantity = attribute("quantity", .decimalAttributeType, defaultValue: NSDecimalNumber.zero)
        let oPrice = attribute("price", .decimalAttributeType, defaultValue: NSDecimalNumber.zero)
        let oAmount = attribute("amount", .decimalAttributeType, defaultValue: NSDecimalNumber.zero)
        let oStatus = attribute("status", .stringAttributeType)
        let oCreatedAt = attribute("createdAt", .dateAttributeType)
        order.properties = [oClientID, oCoinID, oSide, oQuantity, oPrice, oAmount, oStatus, oCreatedAt]
        order.uniquenessConstraints = [[oClientID]]

        model.entities = [watchlist, snapshot, chart, account, position, order]
        return model
    }

    private static func attribute(_ name: String,
                                  _ type: NSAttributeType,
                                  optional: Bool = false,
                                  defaultValue: Any? = nil) -> NSAttributeDescription {
        let attribute = NSAttributeDescription()
        attribute.name = name
        attribute.attributeType = type
        attribute.isOptional = optional
        if let defaultValue = defaultValue {
            attribute.defaultValue = defaultValue
        }
        return attribute
    }
}
