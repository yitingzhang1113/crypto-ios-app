//
//  WatchlistPresenter.swift
//  CryptoApp
//
//  Converts interactor data into ready-to-render view state and owns the Rx
//  subscription that keeps the screen in sync with persisted changes. All
//  number/relative-date formatting lives here, not in the view.
//

import Foundation
import RxSwift

final class WatchlistPresenter: WatchlistPresenterInput {

    private weak var view: WatchlistView?
    private let interactor: WatchlistInteractorInput
    private let router: WatchlistRouting
    private let disposeBag = DisposeBag()

    private let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter
    }()

    init(view: WatchlistView, interactor: WatchlistInteractorInput, router: WatchlistRouting) {
        self.view = view
        self.interactor = interactor
        self.router = router
    }

    func viewDidLoad() {
        view?.render(.loading)
        reload()

        // Re-render whenever the watchlist or cached quotes change, debounced so
        // a burst of background writes collapses into a single UI update.
        interactor.changes
            .debounce(.milliseconds(150), scheduler: MainScheduler.instance)
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] in self?.reload() })
            .disposed(by: disposeBag)
    }

    func didTapRemove(coinID: String) {
        interactor.remove(coinID: coinID)
    }

    func didMoveRow(coinIDs: [String]) {
        interactor.reorder(coinIDs: coinIDs)
    }

    func didSelect(coinID: String) {
        guard let item = interactor.loadItems().first(where: { $0.entry.coinID == coinID }) else { return }
        router.openDetail(for: item)
    }

    // MARK: - Rendering

    private func reload() {
        let items = interactor.loadItems()
        guard !items.isEmpty else {
            view?.render(.empty)
            return
        }
        let rows = items.map(makeRow)
        let updatedText = interactor.lastUpdated().map { date in
            "Updated \(relativeFormatter.localizedString(for: date, relativeTo: Date()))"
        }
        view?.render(.loaded(rows: rows, updatedText: updatedText))
    }

    private func makeRow(_ item: WatchlistDisplayItem) -> WatchlistRowViewState {
        let snapshot = item.snapshot
        let title = snapshot?.name ?? item.entry.coinID.capitalized
        let symbol = (snapshot?.symbol ?? item.entry.coinID).uppercased()
        let image = snapshot?.image ?? ""

        let priceText: String
        let changeText: String
        let isUp: Bool
        let isFlat: Bool

        if let snapshot = snapshot {
            priceText = "$\(snapshot.price)"
            isUp = snapshot.change24h > 0
            isFlat = snapshot.change24h == 0
            let formatted = String(format: "%.2f", snapshot.change24h)
            changeText = isUp ? "+\(formatted)" : formatted
        } else {
            // Watched before any quote was cached (e.g. offline first launch).
            priceText = "—"
            changeText = ""
            isUp = false
            isFlat = true
        }

        return WatchlistRowViewState(coinID: item.entry.coinID,
                                     title: title,
                                     symbol: symbol,
                                     image: image,
                                     priceText: priceText,
                                     changeText: changeText,
                                     isUp: isUp,
                                     isFlat: isFlat)
    }
}
