//
//  ManagedObjects.swift
//  CryptoApp
//
//  NSManagedObject subclasses for the programmatic Core Data model defined in
//  CoreDataStack. These are the only types that touch Core Data directly; every
//  value that leaves the persistence layer is a plain Swift struct (see
//  WatchlistContracts) so managed objects never escape their context.
//

import Foundation
import CoreData

@objc(WatchlistItem)
final class WatchlistItem: NSManagedObject {
    @NSManaged var coinID: String
    @NSManaged var addedAt: Date
    @NSManaged var sortOrder: Int64
}

@objc(QuoteSnapshot)
final class QuoteSnapshot: NSManagedObject {
    @NSManaged var coinID: String
    @NSManaged var name: String?
    @NSManaged var symbol: String?
    @NSManaged var image: String?
    @NSManaged var price: Double
    @NSManaged var change24h: Double
    @NSManaged var fetchedAt: Date
}

@objc(ChartCache)
final class ChartCache: NSManagedObject {
    @NSManaged var coinID: String
    @NSManaged var interval: String
    @NSManaged var pointsData: Data?
    @NSManaged var fetchedAt: Date
}

// MARK: - Paper trading

/// The single simulated cash account. Money is stored as NSDecimalNumber and
/// computed in Decimal to avoid binary floating-point rounding on currency.
@objc(PaperAccount)
final class PaperAccount: NSManagedObject {
    @NSManaged var accountID: String
    @NSManaged var cashBalance: NSDecimalNumber
}

/// A holding: quantity of a coin and its average cost basis per unit.
@objc(Position)
final class Position: NSManagedObject {
    @NSManaged var coinID: String
    @NSManaged var quantity: NSDecimalNumber
    @NSManaged var averageCost: NSDecimalNumber
}

/// A filled simulated order. `clientOrderID` is unique so a resubmission of the
/// same intended order is idempotent.
@objc(PaperOrder)
final class PaperOrder: NSManagedObject {
    @NSManaged var clientOrderID: String
    @NSManaged var coinID: String
    @NSManaged var side: String
    @NSManaged var quantity: NSDecimalNumber
    @NSManaged var price: NSDecimalNumber
    @NSManaged var amount: NSDecimalNumber
    @NSManaged var status: String
    @NSManaged var createdAt: Date
}
