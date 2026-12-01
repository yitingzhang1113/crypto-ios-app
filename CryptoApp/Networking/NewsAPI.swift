//
//  NewsAPI.swift
//  CryptoApp
//
//  Created by Serkan on 13.05.2022.
//

import Foundation


enum NewsAPI {
    case fetchNews
}


extension NewsAPI: NewsAPISettings {
    var scheme: String {
        return "https"
    }
    
    var host: String {
        return "newsapi.org"
    }
    
    var path: String {
        return "/v2/"
    }
    
    var parameterPage: String {
        return "everything?q=bitcoin&sortBy=popularity&page="
    }
    
    // Paste your own newsapi.org key here (see README). Kept out of source
    // control so the repo doesn't ship a live secret.
    var apiKey: String {
        return "&apiKey=YOUR_NEWSAPI_KEY"
    }

    /// True once a real key has replaced the placeholder.
    var isAPIKeyConfigured: Bool {
        !apiKey.contains("YOUR_NEWSAPI_KEY") && !apiKey.isEmpty
    }

    func getNews(page: Int) -> String {
        return "\(scheme)://\(host)\(path)\(parameterPage)\(page)\(apiKey)"
    }
}
