//
//  TradeRouter.swift
//  CryptoApp
//

import Foundation
import UIKit

final class TradeRouter: TradeRouting {

    weak var viewController: UIViewController?

    func finish() {
        viewController?.navigationController?.popViewController(animated: true)
    }
}
