//
//  WatchlistCell.swift
//  CryptoApp
//
//  Watchlist row. Auto Layout throughout and Dynamic Type via text styles so
//  the row grows with the user's preferred content size.
//

import Foundation
import UIKit

final class WatchlistCell: UITableViewCell {

    static let reuseId = "watchlistCell"

    private let coinImageView: UIImageView = {
        let imageView = UIImageView()
        imageView.translatesAutoresizingMaskIntoConstraints = false
        imageView.clipsToBounds = true
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()

    private let nameLabel: UILabel = {
        let label = UILabel()
        label.textColor = .white
        label.font = UIFont.preferredFont(forTextStyle: .headline)
        label.adjustsFontForContentSizeCategory = true
        return label
    }()

    private let symbolLabel: UILabel = {
        let label = UILabel()
        label.textColor = .systemGray
        label.font = UIFont.preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        return label
    }()

    private let priceLabel: UILabel = {
        let label = UILabel()
        label.textColor = .white
        label.textAlignment = .right
        label.font = UIFont.preferredFont(forTextStyle: .headline)
        label.adjustsFontForContentSizeCategory = true
        return label
    }()

    private let changeLabel: UILabel = {
        let label = UILabel()
        label.textAlignment = .right
        label.font = UIFont.preferredFont(forTextStyle: .subheadline)
        label.adjustsFontForContentSizeCategory = true
        return label
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        backgroundColor = .black
        selectionStyle = .none
        configureLayout()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func setSelected(_ selected: Bool, animated: Bool) {
        backgroundColor = .black
    }

    func configure(with row: WatchlistRowViewState) {
        nameLabel.text = row.title
        symbolLabel.text = row.symbol
        priceLabel.text = row.priceText
        changeLabel.text = row.changeText
        if row.isFlat {
            changeLabel.textColor = .systemGray
        } else {
            changeLabel.textColor = row.isUp ? .systemGreen : .systemRed
        }
        if row.image.isEmpty {
            coinImageView.image = UIImage(systemName: "bitcoinsign.circle")
            coinImageView.tintColor = .systemGray
        } else {
            coinImageView.setImage(imageUrl: row.image)
        }
    }

    private func configureLayout() {
        let namesStack = UIStackView(arrangedSubviews: [nameLabel, symbolLabel])
        namesStack.axis = .vertical
        namesStack.spacing = 2

        let priceStack = UIStackView(arrangedSubviews: [priceLabel, changeLabel])
        priceStack.axis = .vertical
        priceStack.spacing = 2
        priceStack.setContentHuggingPriority(.required, for: .horizontal)

        let rowStack = UIStackView(arrangedSubviews: [coinImageView, namesStack, priceStack])
        rowStack.axis = .horizontal
        rowStack.alignment = .center
        rowStack.spacing = 12
        rowStack.translatesAutoresizingMaskIntoConstraints = false
        contentView.addSubview(rowStack)

        NSLayoutConstraint.activate([
            coinImageView.widthAnchor.constraint(equalToConstant: 40),
            coinImageView.heightAnchor.constraint(equalToConstant: 40),

            rowStack.topAnchor.constraint(equalTo: contentView.topAnchor, constant: 12),
            rowStack.bottomAnchor.constraint(equalTo: contentView.bottomAnchor, constant: -12),
            rowStack.leadingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.leadingAnchor),
            rowStack.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor),
        ])
    }
}
