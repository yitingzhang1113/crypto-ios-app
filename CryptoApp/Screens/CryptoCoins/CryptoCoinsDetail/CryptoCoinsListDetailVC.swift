//
//  CryptoCoinsListDetailVC.swift
//  CryptoApp
//
//  Created by Serkan on 13.05.2022.
//

import Foundation
import UIKit
import RxSwift
import RxCocoa


class CryptoCoinsListDetailVC: UIViewController {

    private let disposeBag = DisposeBag()
    private var currentItem: CryptoPresentation?

    var cryptoImageView: UIImageView = {
        let iv = UIImageView()
        iv.heightAnchor.constraint(equalToConstant: 90).isActive = true
        iv.widthAnchor.constraint(equalToConstant: 90).isActive = true
        iv.clipsToBounds = true
        return iv
    }()
    
    var nameLabel: UILabel = {
        let nLabel = UILabel()
        nLabel.textColor = .white
        nLabel.adjustsFontSizeToFitWidth = true
        nLabel.font = UIFont.systemFont(ofSize: 25, weight: .medium)
        return nLabel
    }()
    
    var symbolLabel: UILabel = {
        let nLabel = UILabel()
        nLabel.textColor = .systemGray
        nLabel.adjustsFontSizeToFitWidth = true
        nLabel.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        return nLabel
    }()
    
    
    let priceChartView: PriceChartView = {
        let chart = PriceChartView()
        chart.translatesAutoresizingMaskIntoConstraints = false
        return chart
    }()

    lazy var rangeControl: UISegmentedControl = {
        let control = UISegmentedControl(items: ["24H", "7D"])
        control.translatesAutoresizingMaskIntoConstraints = false
        control.selectedSegmentIndex = 1 // default to the full 7-day sparkline
        control.selectedSegmentTintColor = .systemGray
        control.addTarget(self, action: #selector(rangeChanged), for: .valueChanged)
        return control
    }()

    /// Full price series for the current coin; range selection slices this.
    private var priceSeries: [Double] = []
    /// Header price shown when not scrubbing.
    private var defaultPriceText = ""
    
    var currentPriceLabel: UILabel = {
        let nLabel = UILabel()
        nLabel.textColor = .white
        nLabel.textAlignment = .right
        nLabel.adjustsFontSizeToFitWidth = true
        nLabel.font = UIFont.systemFont(ofSize: 20, weight: .medium)
        return nLabel
    }()
    
    var priceChangeLabel: UILabel = {
        let nLabel = UILabel()
        nLabel.textAlignment = .right
        nLabel.adjustsFontSizeToFitWidth = true
        nLabel.font = UIFont.systemFont(ofSize: 15, weight: .medium)
        return nLabel
    }()
    
    var sellButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle("Sell Now", for: .normal)
        button.layer.cornerRadius = 10
        button.layer.borderWidth = 1
        button.layer.borderColor = UIColor.systemGray3.cgColor
        button.tintColor = .white
        button.backgroundColor = .systemRed
        button.titleLabel?.font = UIFont.preferredFont(forTextStyle: .headline)
        return button
    }()
    
    var buyButton: UIButton = {
        let button = UIButton(type: .system)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.setTitle("Buy Now", for: .normal)
        button.layer.cornerRadius = 10
        button.layer.borderWidth = 1
        button.layer.borderColor = UIColor.systemGray3.cgColor
        button.tintColor = .white
        button.backgroundColor = .systemGreen
        button.titleLabel?.font = UIFont.preferredFont(forTextStyle: .headline)
        return button
    }()
     
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configureDetailVC()
    }
    
    func configureChartView(viewModel: CryptoPresentation) {
        priceSeries = viewModel.price
        priceChartView.lineColor = viewModel.priceChange < 0 ? .systemRed : .systemGreen
        applyRange(animation: .draw)

        // While scrubbing, show the selected point's price in the header; when
        // the touch lifts, restore the coin's current price.
        priceChartView.onScrub = { [weak self] value in
            guard let self = self else { return }
            if let value = value {
                self.currentPriceLabel.text = String(format: "$%.2f", value)
            } else {
                self.currentPriceLabel.text = self.defaultPriceText
            }
        }
    }

    private func applyRange(animation: PriceChartView.Animation) {
        let series: [Double]
        if rangeControl.selectedSegmentIndex == 0 {
            // 24H ≈ the most recent 1/7 of the 7-day sparkline. (Per-interval
            // network fetch + ChartCache is the next milestone.)
            let count = max(1, priceSeries.count / 7)
            series = Array(priceSeries.suffix(count))
        } else {
            series = priceSeries
        }
        priceChartView.setData(series, animation: animation)
    }

    @objc private func rangeChanged() {
        applyRange(animation: .fade)
    }
    
    func configureDetailVC(){
        
        let namesStackView = UIStackView(arrangedSubviews: [
            nameLabel, symbolLabel
        ])
        namesStackView.axis = .vertical
        namesStackView.contentMode = .center
        
        let priceStackView = UIStackView(arrangedSubviews: [
            currentPriceLabel, priceChangeLabel
        ])
        priceStackView.axis = .vertical
        priceStackView.contentMode = .center
        
        let itemsStackView = UIStackView(arrangedSubviews: [
            cryptoImageView, namesStackView, priceStackView
        ])
        itemsStackView.spacing = 10
        
        let buttonStackView = UIStackView(arrangedSubviews: [
            sellButton, buyButton
        ])
        buttonStackView.spacing = 10
        buyButton.addTarget(self, action: #selector(didTapBuy), for: .touchUpInside)
        sellButton.addTarget(self, action: #selector(didTapSell), for: .touchUpInside)
        
        view.addSubview(itemsStackView)
        view.addSubview(priceChartView)
        view.addSubview(rangeControl)
        view.addSubview(buttonStackView)
        itemsStackView.translatesAutoresizingMaskIntoConstraints = false
        buttonStackView.translatesAutoresizingMaskIntoConstraints = false

        NSLayoutConstraint.activate([

            itemsStackView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            itemsStackView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            itemsStackView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            itemsStackView.heightAnchor.constraint(equalToConstant: 90),

            priceChartView.topAnchor.constraint(equalTo: itemsStackView.bottomAnchor, constant: 10),
            priceChartView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            priceChartView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            priceChartView.bottomAnchor.constraint(equalTo: rangeControl.topAnchor, constant: -10),

            rangeControl.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            rangeControl.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -10),
            rangeControl.heightAnchor.constraint(equalToConstant: 32),
            rangeControl.bottomAnchor.constraint(equalTo: buttonStackView.topAnchor, constant: -12),

            buttonStackView.heightAnchor.constraint(equalToConstant: 60),
            buttonStackView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 10),
            buttonStackView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -10),
            buttonStackView.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor),
            
            sellButton.leadingAnchor.constraint(equalTo: buttonStackView.leadingAnchor),
            sellButton.trailingAnchor.constraint(equalTo: buttonStackView.centerXAnchor,constant: -5),
            buyButton.trailingAnchor.constraint(equalTo: buttonStackView.trailingAnchor),
            buyButton.leadingAnchor.constraint(equalTo: buttonStackView.centerXAnchor,constant: 5),
        ])
    }
}


extension CryptoCoinsListDetailVC {
    func setupUI(item: CryptoPresentation) {
        title = "Currency"
        currentItem = item
        configureWatchButton()
        nameLabel.text = item.name
        symbolLabel.text = item.symbol
        if item.priceChange > 0 {
            priceChangeLabel.textColor = .green
            priceChangeLabel.text = "+\(String(format: "%.2f", item.priceChange))"
        }else {
            priceChangeLabel.textColor = .red
            priceChangeLabel.text = "\(String(format: "%.2f", item.priceChange))"
        }
        defaultPriceText = "$\(item.currentPrice)"
        currentPriceLabel.text = defaultPriceText
        cryptoImageView.setImage(imageUrl: item.image)
        configureChartView(viewModel: item)

        // Reactively mirror the watchlist membership onto the star button so it
        // stays correct even when toggled from the markets list or watchlist.
        WatchlistRepository.shared.watchedCoinIDs
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] ids in
                guard let self = self, let coinID = self.currentItem?.id else { return }
                self.updateWatchButton(watched: ids.contains(coinID))
            })
            .disposed(by: disposeBag)
    }
}

// MARK: - Watchlist star

extension CryptoCoinsListDetailVC {

    func configureWatchButton() {
        let button = UIBarButtonItem(image: UIImage(systemName: "star"),
                                     style: .plain,
                                     target: self,
                                     action: #selector(didTapWatch))
        button.tintColor = .systemYellow
        navigationItem.rightBarButtonItem = button
    }

    @objc func didTapWatch() {
        guard let item = currentItem else { return }
        // When adding, cache the current quote so the coin displays data offline
        // from the watchlist. When removing, leave the snapshot untouched.
        if !WatchlistRepository.shared.isWatched(item.id) {
            WatchlistRepository.shared.cacheSnapshot(
                QuoteSnapshotData(coinID: item.id,
                                  name: item.name,
                                  symbol: item.symbol,
                                  image: item.image,
                                  price: item.currentPrice,
                                  change24h: item.priceChange,
                                  fetchedAt: Date())
            )
        }
        WatchlistRepository.shared.toggle(coinID: item.id)
    }

    func updateWatchButton(watched: Bool) {
        navigationItem.rightBarButtonItem?.image = UIImage(systemName: watched ? "star.fill" : "star")
    }
}

// MARK: - Paper trading entry points

extension CryptoCoinsListDetailVC {

    @objc func didTapBuy() { openTrade(side: .buy) }
    @objc func didTapSell() { openTrade(side: .sell) }

    private func openTrade(side: OrderSide) {
        guard let item = currentItem else { return }
        let quote = TradeQuote(coinID: item.id,
                               name: item.name,
                               symbol: item.symbol,
                               image: item.image,
                               price: Decimal(item.currentPrice),
                               capturedAt: Date())
        let tradeVC = TradeModuleBuilder.build(quote: quote, side: side)
        navigationController?.pushViewController(tradeVC, animated: true)
    }
}
