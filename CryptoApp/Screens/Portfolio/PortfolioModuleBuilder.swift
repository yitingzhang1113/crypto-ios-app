//
//  PortfolioModuleBuilder.swift
//  CryptoApp
//

import Foundation
import UIKit

enum PortfolioModuleBuilder {

    static func build() -> UIViewController {
        let view = PortfolioViewController()
        let interactor = PortfolioInteractor()
        let presenter = PortfolioPresenter(view: view, interactor: interactor)
        view.presenter = presenter
        return view
    }
}
