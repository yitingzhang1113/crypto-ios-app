//
//  TradeViewController.swift
//  CryptoApp
//
//  Paper-trading form (VIPER view). RxSwift binds the quantity field and the
//  buy/sell selector to the presenter; the presenter pushes validated state
//  back via `render`. Clearly labelled PAPER TRADING.
//

import Foundation
import UIKit
import RxSwift
import RxCocoa

final class TradeViewController: UIViewController {

    var presenter: TradePresenterInput!
    private let disposeBag = DisposeBag()

    private let paperBadge: UILabel = {
        let label = UILabel()
        label.text = "  PAPER TRADING  "
        label.textColor = .black
        label.backgroundColor = .systemYellow
        label.font = UIFont.systemFont(ofSize: 12, weight: .bold)
        label.textAlignment = .center
        label.layer.cornerRadius = 4
        label.clipsToBounds = true
        return label
    }()

    private let coinTitleLabel = TradeViewController.makeLabel(style: .title2, color: .white)
    private let priceLabel = TradeViewController.makeLabel(style: .body, color: .systemGray)

    private let sideControl: UISegmentedControl = {
        let control = UISegmentedControl(items: [OrderSide.buy.displayName, OrderSide.sell.displayName])
        control.selectedSegmentIndex = 0
        return control
    }()

    private let quantityField: UITextField = {
        let field = UITextField()
        field.placeholder = "Quantity"
        field.borderStyle = .roundedRect
        field.keyboardType = .decimalPad
        field.font = UIFont.preferredFont(forTextStyle: .body)
        field.adjustsFontForContentSizeCategory = true
        return field
    }()

    private let estimateLabel = TradeViewController.makeLabel(style: .headline, color: .white)
    private let availabilityLabel = TradeViewController.makeLabel(style: .footnote, color: .systemGray)
    private let validationLabel = TradeViewController.makeLabel(style: .footnote, color: .systemRed)

    private let confirmButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Confirm", for: .normal)
        button.titleLabel?.font = UIFont.preferredFont(forTextStyle: .headline)
        button.tintColor = .white
        button.backgroundColor = .systemGreen
        button.layer.cornerRadius = 10
        return button
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        title = "Trade"
        configureLayout()
        configureBindings()
        configureKeyboardToolbar()
        presenter.viewDidLoad()
    }

    // MARK: - Setup

    private func configureLayout() {
        validationLabel.numberOfLines = 0
        let stack = UIStackView(arrangedSubviews: [
            paperBadge, coinTitleLabel, priceLabel, sideControl,
            quantityField, estimateLabel, availabilityLabel, validationLabel, confirmButton,
        ])
        stack.axis = .vertical
        stack.spacing = 14
        stack.setCustomSpacing(24, after: validationLabel)
        stack.translatesAutoresizingMaskIntoConstraints = false
        paperBadge.setContentHuggingPriority(.required, for: .horizontal)
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            confirmButton.heightAnchor.constraint(equalToConstant: 50),
        ])
    }

    private func configureBindings() {
        quantityField.rx.text
            .skip(1) // ignore the initial nil
            .subscribe(onNext: { [weak self] text in
                self?.presenter.didChangeQuantity(text)
            })
            .disposed(by: disposeBag)

        sideControl.rx.selectedSegmentIndex
            .skip(1)
            .subscribe(onNext: { [weak self] index in
                self?.presenter.didChangeSide(index == 0 ? .buy : .sell)
            })
            .disposed(by: disposeBag)

        confirmButton.rx.tap
            .subscribe(onNext: { [weak self] in
                guard let self = self else { return }
                self.view.endEditing(true)
                self.confirmButton.isEnabled = false
                self.presenter.didTapConfirm()
            })
            .disposed(by: disposeBag)
    }

    private func configureKeyboardToolbar() {
        let toolbar = UIToolbar()
        toolbar.sizeToFit()
        let flexible = UIBarButtonItem(barButtonSystemItem: .flexibleSpace, target: nil, action: nil)
        let done = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(dismissKeyboard))
        toolbar.items = [flexible, done]
        quantityField.inputAccessoryView = toolbar
    }

    @objc private func dismissKeyboard() {
        view.endEditing(true)
    }

    private static func makeLabel(style: UIFont.TextStyle, color: UIColor) -> UILabel {
        let label = UILabel()
        label.font = UIFont.preferredFont(forTextStyle: style)
        label.adjustsFontForContentSizeCategory = true
        label.textColor = color
        label.numberOfLines = 0
        return label
    }
}

// MARK: - TradeView

extension TradeViewController: TradeView {

    func render(_ state: TradeViewState) {
        coinTitleLabel.text = state.coinTitle
        priceLabel.text = state.priceText
        sideControl.selectedSegmentIndex = state.side == .buy ? 0 : 1
        estimateLabel.text = state.estimateText
        availabilityLabel.text = state.availabilityText
        validationLabel.text = state.validationMessage
        validationLabel.isHidden = state.validationMessage == nil
        confirmButton.isEnabled = state.confirmEnabled
        confirmButton.alpha = state.confirmEnabled ? 1 : 0.5
        confirmButton.backgroundColor = state.side == .buy ? .systemGreen : .systemRed
    }

    func showSuccess(_ result: OrderResult) {
        let message = "\(result.side.displayName) filled\n\(Formatting.amount(result.quantity)) @ \(Formatting.currency(result.price))"
        TransactionSuccessView.present(over: view, message: message) { [weak self] in
            self?.presenter.didAcknowledgeSuccess()
        }
    }

    func showError(_ message: String) {
        confirmButton.isEnabled = true
        confirmButton.alpha = 1
        let alert = UIAlertController(title: "Order not placed", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        present(alert, animated: true)
    }
}
