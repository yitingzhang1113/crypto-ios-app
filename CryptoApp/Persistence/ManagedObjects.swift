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
