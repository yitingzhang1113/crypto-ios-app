//
//  CryptoListViewController.swift
//  CryptoApp
//
//  Created by Serkan on 5.05.2022.
//

import Foundation
import UIKit
import RxSwift
import RxCocoa


class CryptoListViewController: UIViewController, UIScrollViewDelegate {
    
    var cryptoTableView: UITableView = {
        let cryptTableView = UITableView()
        cryptTableView.rowHeight = 100
        cryptTableView.backgroundColor = .black
        cryptTableView.separatorColor = UIColor.systemGray4.withAlphaComponent(0.2)
        cryptTableView.register(CryptoListCell.self, forCellReuseIdentifier: CryptoListCell.reuseId)
        return cryptTableView
    }()
    
    let activityIndicatorview = UIActivityIndicatorView()
    let viewModel = CryptoListViewModel()
    private let disposeBag = DisposeBag()
    
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        configureTableView()
        setupBinding()
    }
    
    func configureTableView() {
        view.addSubview(cryptoTableView)
        cryptoTableView.frame = view.bounds
    }
    
    func setupBinding(){
        viewModel.loading.asObservable()
            .observe(on: MainScheduler.instance)
            .bind(to: activityIndicatorview.rx.isAnimating)
            .disposed(by: disposeBag)
        
        viewModel.loadPageTrigger.onNext(())
        
        viewModel.cryptos.bind(to: cryptoTableView.rx.items(cellIdentifier: CryptoListCell.reuseId, cellType: CryptoListCell.self)) { index, item, cell in
            cell.configureCellItems(item: item)
            cell.configureChartView(viewModel: item)
            cell.setWatched(WatchlistRepository.shared.isWatched(item.id))
            cell.onToggleWatch = {
                // Cache the latest quote so the coin still shows data offline,
                // then flip its watchlist membership.
                WatchlistRepository.shared.cacheSnapshot(
                    QuoteSnapshotData(coinID: item.id,
                                      name: item.name,
                                      symbol: item.symbol,
                                      image: item.image,
                                      price: item.currentPrice,
                                      change24h: item.priceChange,
                                      fetchedAt: Date())
                )
                WatchlistRepository.shared.toggle(coinID: item.id)
            }
        }.disposed(by: disposeBag)

        // Keep the star glyphs in sync when the watchlist changes elsewhere
        // (detail screen, watchlist tab). `reloadData` re-runs the bind closure
        // above, which re-reads `isWatched` for every visible row.
        WatchlistRepository.shared.watchedCoinIDs
            .skip(1)
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] _ in
                self?.cryptoTableView.reloadData()
            })
            .disposed(by: disposeBag)
        
        cryptoTableView.rx.modelSelected(CryptoPresentation.self)
            .subscribe(onNext: { item in
                let destVC = CryptoCoinsListDetailVC()
                destVC.setupUI(item: item)
                self.navigationController?.pushViewController(destVC, animated: true)
            }).disposed(by: disposeBag)
        
        cryptoTableView.rx.setDelegate(self).disposed(by: disposeBag)
        
        cryptoTableView.rx.reachedBottom
            .bind(to: viewModel.loadNextPageTrigger)
            .disposed(by: disposeBag)
    }
}
