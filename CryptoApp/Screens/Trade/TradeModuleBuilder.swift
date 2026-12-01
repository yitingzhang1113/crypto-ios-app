//
//  TradeModuleBuilder.swift
//  CryptoApp
//

import Foundation
import UIKit

enum TradeModuleBuilder {

    static func build(quote: TradeQuote, side: OrderSide) -> UIViewController {
        let view = TradeViewController()
        let interactor = TradeInteractor()
        let router = TradeRouter()
        let presenter = TradePresenter(view: view, interactor: interactor, router: router,
                                       quote: quote, side: side)
        view.presenter = presenter
        router.viewController = view
        return view
    }
}
