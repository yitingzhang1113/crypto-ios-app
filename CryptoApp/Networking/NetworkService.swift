//
//  NetworkService.swift
//  CryptoApp
//
//  Created by Serkan on 5.05.2022.
//

import Foundation
import RxSwift
import Alamofire
import Differentiator



protocol CryptoServiceProtocol {
    func fetchCryptoNews(page: Int) -> Observable<CryptoNews>
    func fetchCryptos(page: Int, perPage: Int) -> Observable<[Cryptos]>
}


class CryptoService: CryptoServiceProtocol {

    func fetchCryptoNews(page: Int) -> Observable<CryptoNews> {
        // Fail fast and clearly when no key is configured, instead of making a
        // doomed request whose decode failure would look like a generic error.
        guard NewsAPI.fetchNews.isAPIKeyConfigured else {
            return .error(NetworkError.missingAPIKey)
        }
        return request(url: URL(string: NewsAPI.fetchNews.getNews(page: page))!)
    }

    func fetchCryptos(page: Int, perPage: Int) -> Observable<[Cryptos]> {
        return request(url: URL(string: CryptoAPI.fetchCrypto.getCrypto(page: page, perPage: perPage))!)
    }

    func request<T: Decodable>(url: URL) -> Observable<T> {
        return Observable.create { observer -> Disposable in
            let dataRequest = AF.request(url).responseData { response in
                let statusCode = response.response?.statusCode

                switch response.result {
                case let .success(data):
                    // Treat a non-2xx response as an error even when the body
                    // decodes (NewsAPI returns JSON error envelopes on 401/429).
                    if let code = statusCode, !(200..<300).contains(code) {
                        CryptoService.log(url: url, status: code, detail: "non-success status")
                        observer.onError(NetworkError.httpStatus(code: code))
                        return
                    }
                    do {
                        let decoder = JSONDecoder()
                        decoder.dateDecodingStrategy = .iso8601
                        let decoded = try decoder.decode(T.self, from: data)
                        observer.onNext(decoded)
                        observer.onCompleted()
                    } catch {
                        // DecodingError describes JSON shape, not credentials.
                        CryptoService.log(url: url, status: statusCode, detail: "decode failure: \(error)")
                        observer.onError(NetworkError.decodeError)
                    }

                case let .failure(afError):
                    if let code = statusCode, !(200..<300).contains(code) {
                        CryptoService.log(url: url, status: code, detail: "http error")
                        observer.onError(NetworkError.httpStatus(code: code))
                    } else {
                        CryptoService.log(url: url, status: statusCode, detail: "transport: \(afError.localizedDescription)")
                        observer.onError(NetworkError.transport(message: afError.localizedDescription))
                    }
                }
            }
            // Cancel the in-flight request when the subscription is disposed
            // (e.g. flatMapLatest switching to a newer request, or the screen
            // going away). Previously this was a no-op, leaking requests and
            // letting stale responses land.
            return Disposables.create {
                dataRequest.cancel()
            }
        }
    }

    /// Log an endpoint + status for diagnostics with the query string removed —
    /// the query carries the API key, which must never be logged.
    private static func log(url: URL, status: Int?, detail: String) {
        var components = URLComponents(url: url, resolvingAgainstBaseURL: false)
        components?.query = nil
        let endpoint = components?.url?.absoluteString ?? url.host ?? "request"
        let statusText = status.map(String.init) ?? "nil"
        print("[CryptoService] \(endpoint) status=\(statusText) — \(detail)")
    }
}
