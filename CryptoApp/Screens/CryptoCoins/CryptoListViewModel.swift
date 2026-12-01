//
//  CryptoListViewModel.swift
//  CryptoApp
//
//  Created by Serkan on 5.05.2022.
//

import Foundation
import RxSwift
import RxCocoa
import Kingfisher
import Differentiator


final class CryptoListViewModel {

    /// Whether an emitted page replaces the list (first page / refresh) or is
    /// appended to it (subsequent pages).
    private enum PageKind {
        case first
        case next
    }

    var service: CryptoServiceProtocol
    private let perPage = 20
    private var page = 1

    let cryptos: BehaviorSubject<[CryptoPresentation]> = .init(value: [])
    let loading: Observable<Bool>
    let loadPageTrigger = PublishSubject<Void>()
    let loadNextPageTrigger = PublishSubject<Void>()
    var loadingIndicator: ActivityIndicator
    let error = PublishSubject<Swift.Error>()
    let disposeBag = DisposeBag()

    init(service: CryptoServiceProtocol = CryptoService()) {
        self.service = service
        loadingIndicator = ActivityIndicator()
        loading = loadingIndicator.asObservable()

        // First page / pull-to-refresh: reset to page 1 and replace the list.
        let firstRequest = loading
            .sample(loadPageTrigger)
            .filter { !$0 }
            .flatMapLatest { [weak self] _ -> Observable<(PageKind, [CryptoPresentation])> in
                guard let self = self else { return .empty() }
                self.page = 1
                return self.fetch(page: self.page, kind: .first)
            }

        // Reached bottom: advance one page and append the results.
        let nextRequest = loading
            .sample(loadNextPageTrigger)
            .filter { !$0 }
            .flatMapLatest { [weak self] _ -> Observable<(PageKind, [CryptoPresentation])> in
                guard let self = self else { return .empty() }
                self.page += 1
                return self.fetch(page: self.page, kind: .next)
            }

        Observable.merge(firstRequest, nextRequest)
            .scan([CryptoPresentation]()) { accumulated, result in
                let (kind, items) = result
                switch kind {
                case .first: return items
                case .next:  return accumulated + items
                }
            }
            .observe(on: MainScheduler.instance)
            .bind(to: cryptos)
            .disposed(by: disposeBag)
    }

    private func fetch(page: Int, kind: PageKind) -> Observable<(PageKind, [CryptoPresentation])> {
        return service.fetchCryptos(page: page, perPage: perPage)
            .map { items in (kind, items.map(CryptoPresentation.init(crypto:))) }
            .trackActivity(loadingIndicator)
            .do(onError: { [weak self] in self?.error.onNext($0) })
            .catchAndReturn((kind, []))
    }
}
