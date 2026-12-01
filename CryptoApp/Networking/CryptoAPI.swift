//
//  CryptoAPI.swift
//  CryptoApp
//
//  Created by Serkan on 13.05.2022.
//

import Foundation


enum CryptoAPI {
    case fetchCrypto
    case searchCrypto
}

extension CryptoAPI: CryptoAPISetting {
    var scheme: String {
        return "https"
    }
    
    var host: String {
        return "api.coingecko.com"
    }
    
    var path: String {
        return "/api/v3/"
    }
    
    var parameterPage: String {
        return "coins/markets?vs_currency=usd&order=market_cap_desc"
    }

    var parameterUsername: String {
        return "search?query="
    }

    // Real pagination: `page` selects the page, `perPage` is fixed page size.
    // Previously `per_page` was driven by the page number, which refetched an
    // ever-growing list instead of advancing to the next page.
    func getCrypto(page: Int, perPage: Int) -> String {
        return "\(scheme)://\(host)\(path)\(parameterPage)&per_page=\(perPage)&page=\(page)&sparkline=true&price_change_percentage=24h"
    }
}
