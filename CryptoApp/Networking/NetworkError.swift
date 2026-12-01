//
//  NetworkError.swift
//  CryptoApp
//
//  Created by Serkan on 13.05.2022.
//

import Foundation


/// Typed network failures surfaced by `CryptoService.request`. These carry
/// enough context (HTTP status, decode vs transport) for a user-facing message,
/// without ever embedding credentials.
enum NetworkError: Error, Equatable {
    case missingAPIKey
    case transport(message: String)
    case httpStatus(code: Int)
    case decodeError
    case unknown

    /// Short, recoverable message safe to show in the UI. Never contains a key.
    var userMessage: String {
        switch self {
        case .missingAPIKey:
            return "Add your NewsAPI key in NewsAPI.swift to load news."
        case .transport:
            return "Network error. Check your connection and try again."
        case let .httpStatus(code):
            switch code {
            case 401, 403:
                return "The news request was rejected (HTTP \(code)). Check your NewsAPI key."
            case 429:
                return "Rate limited by NewsAPI (HTTP 429). Try again shortly."
            default:
                return "The news request failed (HTTP \(code))."
            }
        case .decodeError:
            return "Couldn't read the news response. Please try again."
        case .unknown:
            return "Something went wrong loading news. Please try again."
        }
    }
}
