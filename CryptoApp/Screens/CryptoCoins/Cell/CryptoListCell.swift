//
//  CryptoListCell.swift
//  CryptoApp
//
//  Created by Serkan on 5.05.2022.
//

import Foundation
import UIKit


class CryptoListCell: UITableViewCell {
    
    static let reuseId = "cryptoListCell"
    
    var nameLabel: UILabel = {
        let nLabel = UILabel()
        nLabel.textColor = .white
        nLabel.adjustsFontSizeToFitWidth = true
        nLabel.font = UIFont.systemFont(ofSize: 20, weight: .medium)
        return nLabel
    }()
    
    var symbolLabel: UILabel = {
        let nLabel = UILabel()
        nLabel.textColor = .systemGray
        nLabel.adjustsFontSizeToFitWidth = true
        nLabel.font = UIFont.systemFont(ofSize: 12, weight: .medium)
        return nLabel
    }()
    
    var imageview: UIImageView = {
        let iv = UIImageView()
        iv.widthAnchor.constraint(equalToConstant: 50).isActive = true
        iv.heightAnchor.constraint(equalToConstant: 50).isActive = true
        iv.clipsToBounds = true
        return iv
    }()
    
    let chartView: PriceChartView = {
        let chart = PriceChartView()
        chart.showsGrid = false        // compact sparkline — no grid
        chart.isScrubEnabled = false   // don't steal touches from the cell
        chart.inset = 4
        chart.heightAnchor.constraint(equalToConstant: 65).isActive = true
        return chart
    }()
    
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

        nLabel.font = UIFont.systemFont(ofSize: 12, weight: .medium)
        return nLabel
    }()

    let watchButton: UIButton = {
        let button = UIButton(type: .system)
        button.setImage(UIImage(systemName: "star"), for: .normal)
        button.tintColor = .systemYellow
        button.widthAnchor.constraint(equalToConstant: 34).isActive = true
        return button
    }()

    /// Invoked when the star is tapped. Reassigned on every cell configuration.
    var onToggleWatch: (() -> Void)?

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .black
        watchButton.addTarget(self, action: #selector(didTapWatch), for: .touchUpInside)
        configureStackView()
    }

    @objc private func didTapWatch() {
        onToggleWatch?()
    }

    /// Reflect whether this coin is currently on the watchlist.
    func setWatched(_ watched: Bool) {
        let imageName = watched ? "star.fill" : "star"
        watchButton.setImage(UIImage(systemName: imageName), for: .normal)
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        onToggleWatch = nil
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    override func setSelected(_ selected: Bool, animated: Bool) {
        backgroundColor = .black
    }
    
    func configureCellItems(item: CryptoPresentation) {
        nameLabel.text = item.name
        symbolLabel.text = item.symbol
        currentPriceLabel.text = "$\(item.currentPrice)"
        if item.priceChange > 0 {
            priceChangeLabel.textColor = .green
            priceChangeLabel.text = "+\(String(format: "%.2f", item.priceChange))"
        }else {
            priceChangeLabel.textColor = .red
            priceChangeLabel.text = "\(String(format: "%.2f", item.priceChange))"
        }
        imageview.setImage(imageUrl: item.image)
    }
    
    func configureChartView(viewModel: CryptoPresentation) {
        chartView.lineColor = viewModel.priceChange < 0 ? .systemRed : .systemGreen
        // No animation: cells are reused during scrolling.
        chartView.setData(viewModel.price, animation: .none)
    }
    
    private func configureStackView(){
        let namesStackView = UIStackView(arrangedSubviews: [
            nameLabel, symbolLabel
        ])
        namesStackView.axis = .vertical
        namesStackView.widthAnchor.constraint(equalToConstant: 80).isActive = true
        
        let priceStackView = UIStackView(arrangedSubviews: [
            currentPriceLabel, priceChangeLabel
        ])
        priceStackView.axis = .vertical
        priceStackView.widthAnchor.constraint(equalToConstant: 80).isActive = true
        
        let chartStackView = UIStackView(arrangedSubviews: [
            chartView
        ])
        
        let stackView = UIStackView(arrangedSubviews: [
            imageview, namesStackView, chartStackView, priceStackView, watchButton
        ])
        stackView.spacing = 10
        stackView.alignment = .center
        addSubview(stackView)
        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.topAnchor.constraint(equalTo: topAnchor).isActive = true
        stackView.leadingAnchor.constraint(equalTo: leadingAnchor).isActive = true
        stackView.trailingAnchor.constraint(equalTo: trailingAnchor).isActive = true
        stackView.bottomAnchor.constraint(equalTo: bottomAnchor).isActive = true
        chartView.leadingAnchor.constraint(equalTo: chartStackView.leadingAnchor).isActive = true
        chartView.trailingAnchor.constraint(equalTo: chartStackView.trailingAnchor).isActive = true
    }
}
