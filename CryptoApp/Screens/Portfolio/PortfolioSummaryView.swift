//
//  PortfolioSummaryView.swift
//  CryptoApp
//
//  Header card for the Portfolio screen: total equity plus cash, holdings
//  value, and unrealized P/L. Auto Layout + Dynamic Type.
//

import UIKit

final class PortfolioSummaryView: UIView {

    private let equityLabel = PortfolioSummaryView.makeLabel(.largeTitle, .white)
    private let cashValueLabel = PortfolioSummaryView.makeLabel(.body, .white, align: .right)
    private let holdingsValueLabel = PortfolioSummaryView.makeLabel(.body, .white, align: .right)
    private let plValueLabel = PortfolioSummaryView.makeLabel(.body, .systemGreen, align: .right)

    init() {
        super.init(frame: .zero)
        configure()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        configure()
    }

    func update(_ state: PortfolioSummaryViewState) {
        equityLabel.text = state.equityText
        cashValueLabel.text = state.cashText
        holdingsValueLabel.text = state.holdingsText
        plValueLabel.text = state.plText
        plValueLabel.textColor = state.plPositive ? .systemGreen : .systemRed
    }

    private func configure() {
        backgroundColor = .black

        let badge = PortfolioSummaryView.makeLabel(.caption2, .systemYellow)
        badge.text = "PAPER TRADING · SIMULATED FUNDS"

        let equityCaption = PortfolioSummaryView.makeLabel(.footnote, .systemGray)
        equityCaption.text = "Total equity"

        let rows = UIStackView(arrangedSubviews: [
            row("Cash", cashValueLabel),
            row("Holdings value", holdingsValueLabel),
            row("Unrealized P/L", plValueLabel),
        ])
        rows.axis = .vertical
        rows.spacing = 6

        let stack = UIStackView(arrangedSubviews: [badge, equityCaption, equityLabel, rows])
        stack.axis = .vertical
        stack.spacing = 6
        stack.setCustomSpacing(16, after: equityLabel)
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 16),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -16),
        ])
    }

    private func row(_ title: String, _ valueLabel: UILabel) -> UIStackView {
        let titleLabel = PortfolioSummaryView.makeLabel(.body, .systemGray)
        titleLabel.text = title
        let stack = UIStackView(arrangedSubviews: [titleLabel, valueLabel])
        stack.axis = .horizontal
        stack.distribution = .fill
        return stack
    }

    private static func makeLabel(_ style: UIFont.TextStyle, _ color: UIColor,
                                  align: NSTextAlignment = .natural) -> UILabel {
        let label = UILabel()
        label.font = UIFont.preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = color
        label.textAlignment = align
        label.setContentHuggingPriority(align == .right ? .defaultLow : .defaultHigh, for: .horizontal)
        return label
    }
}
