//
//  NewsListViewModel.swift
//  CryptoApp
//
//  Created by Serkan on 11.05.2022.
//

import Foundation
import UIKit
import RxSwift
import RxCocoa


final class NewsListViewModel {

    /// Whether an emitted page replaces the list (first page / refresh) or is
    /// appended to it (subsequent pages).
    private enum PageKind {
        case first
        case next
    }

    /// The result of one page request. The error is carried as a value so it
    /// never propagates as an Rx error into the UI item stream.
    private struct PageOutcome {
        let kind: PageKind
        let result: Result<[CryptoNewsPresentation], Error>
    }

    var newsService: CryptoServiceProtocol
    private var page = 1

    /// UI item stream — guaranteed never to emit an Rx error.
    let cryptoNews: BehaviorSubject<[CryptoNewsPresentation]> = .init(value: [])
    let loading: Observable<Bool>
    let loadPageTrigger = PublishSubject<Void>()
    let loadNextPageTrigger = PublishSubject<Void>()
    var loadingIndicator: ActivityIndicator

    /// Recoverable, user-facing error messages (no credentials). The view shows
    /// these as an error state; the item stream is untouched.
    private let errorRelay = PublishRelay<String>()
    var errorMessage: Observable<String> { errorRelay.asObservable() }

    private let disposeBag = DisposeBag()

    init(newsService: CryptoServiceProtocol = CryptoService()) {
        self.newsService = newsService
        loadingIndicator = ActivityIndicator()
        loading = loadingIndicator.asObservable()

        let firstRequest = loading
            .sample(loadPageTrigger)
            .filter { !$0 }
            .flatMapLatest { [weak self] _ -> Observable<PageOutcome> in
                guard let self = self else { return .empty() }
                self.page = 1
                return self.fetch(page: self.page, kind: .first)
            }

        let nextRequest = loading
            .sample(loadNextPageTrigger)
            .filter { !$0 }
            .flatMapLatest { [weak self] _ -> Observable<PageOutcome> in
                guard let self = self else { return .empty() }
                self.page += 1
                return self.fetch(page: self.page, kind: .next)
            }

        let outcomes = Observable.merge(firstRequest, nextRequest).share(replay: 1)

        // Items stream: apply successes; on failure keep the existing list
        // (so a failed refresh/next-page preserves what's on screen). Because
        // the failure is a value, this stream can never error the binding.
        outcomes
            .scan([CryptoNewsPresentation]()) { accumulated, outcome in
                switch outcome.result {
                case let .success(items):
                    return outcome.kind == .first ? items : accumulated + items
                case .failure:
                    return accumulated
                }
            }
            .observe(on: MainScheduler.instance)
            .bind(to: cryptoNews)
            .disposed(by: disposeBag)

        // Error stream: surface a recoverable message, separate from the items.
        outcomes
            .compactMap { outcome -> String? in
                guard case let .failure(error) = outcome.result else { return nil }
                return (error as? NetworkError)?.userMessage ?? NetworkError.unknown.userMessage
            }
            .observe(on: MainScheduler.instance)
            .bind(to: errorRelay)
            .disposed(by: disposeBag)
    }

    /// Runs one request and resolves it to a value (never an Rx error), so a
    /// single failure can't terminate the `flatMapLatest` refresh/retry stream.
    private func fetch(page: Int, kind: PageKind) -> Observable<PageOutcome> {
        return newsService.fetchCryptoNews(page: page)
            .map { news in news.articles.map(CryptoNewsPresentation.init(cryptoNews:)) }
            .trackActivity(loadingIndicator)
            .map { PageOutcome(kind: kind, result: .success($0)) }
            .catch { .just(PageOutcome(kind: kind, result: .failure($0))) }
    }
}
