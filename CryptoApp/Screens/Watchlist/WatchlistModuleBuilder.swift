//
//  WatchlistModuleBuilder.swift
//  CryptoApp
//
//  Assembles the Watchlist VIPER module and wires up dependency injection.
//  Callers get back a configured UIViewController and never see the internals.
//

import Foundation
import UIKit

enum WatchlistModuleBuilder {

    static func build(repository: WatchlistRepository = .shared) -> UIViewController {
        let view = WatchlistViewController()
        let interactor = WatchlistInteractor(repository: repository)
        let router = WatchlistRouter()
        let presenter = WatchlistPresenter(view: view, interactor: interactor, router: router)

        view.presenter = presenter
        router.viewController = view

        return view
    }
}
