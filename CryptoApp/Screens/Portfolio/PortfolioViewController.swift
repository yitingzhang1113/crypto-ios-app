//
//  PortfolioViewController.swift
//  CryptoApp
//
//  Portfolio screen: an equity summary header, holdings, and order history.
//

import Foundation
import UIKit

final class PortfolioViewController: UIViewController {

    var presenter: PortfolioPresenterInput!

    private let summaryView = PortfolioSummaryView()
    private var positions: [PortfolioPositionViewState] = []
    private var orders: [PortfolioOrderViewState] = []

    private let tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .grouped)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = .black
        tableView.separatorColor = UIColor.systemGray4.withAlphaComponent(0.2)
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "position")
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "order")
        return tableView
    }()

    private let emptyLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.textColor = .systemGray
        label.textAlignment = .center
        label.numberOfLines = 0
        label.font = UIFont.preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.text = "No holdings yet.\nBuy a coin from its detail screen to start paper trading."
        label.isHidden = true
        return label
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        tableView.dataSource = self
        tableView.tableHeaderView = summaryView
        view.addSubview(tableView)
        view.addSubview(emptyLabel)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            emptyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 32),
            emptyLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -32),
        ])
        presenter.viewDidLoad()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        presenter.viewWillAppear()
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        sizeHeaderToFit()
    }

    private func sizeHeaderToFit() {
        guard let header = tableView.tableHeaderView else { return }
        header.frame.size.width = tableView.bounds.width
        let size = header.systemLayoutSizeFitting(
            CGSize(width: tableView.bounds.width, height: UIView.layoutFittingCompressedSize.height))
        if abs(header.frame.height - size.height) > 0.5 {
            header.frame.size.height = size.height
            tableView.tableHeaderView = header
        }
    }
}

// MARK: - PortfolioView

extension PortfolioViewController: PortfolioView {

    func render(_ state: PortfolioViewState) {
        summaryView.update(state.summary)
        positions = state.positions
        orders = state.orders
        emptyLabel.isHidden = !(positions.isEmpty && orders.isEmpty)
        tableView.reloadData()
    }
}

// MARK: - UITableViewDataSource

extension PortfolioViewController: UITableViewDataSource {

    func numberOfSections(in tableView: UITableView) -> Int { 2 }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        section == 0 ? positions.count : orders.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        if section == 0 { return positions.isEmpty ? nil : "Holdings" }
        return orders.isEmpty ? nil : "Order history"
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        if indexPath.section == 0 {
            let cell = UITableViewCell(style: .value1, reuseIdentifier: "position")
            let row = positions[indexPath.row]
            cell.backgroundColor = .black
            cell.textLabel?.textColor = .white
            cell.textLabel?.text = "\(row.title)  ·  \(row.detailText)"
            cell.textLabel?.font = UIFont.preferredFont(forTextStyle: .subheadline)
            cell.detailTextLabel?.text = "\(row.valueText)  (\(row.plText))"
            cell.detailTextLabel?.textColor = row.plPositive ? .systemGreen : .systemRed
            cell.selectionStyle = .none
            return cell
        } else {
            let cell = UITableViewCell(style: .subtitle, reuseIdentifier: "order")
            let row = orders[indexPath.row]
            cell.backgroundColor = .black
            cell.textLabel?.textColor = row.isBuy ? .systemGreen : .systemRed
            cell.textLabel?.text = "\(row.title)  \(row.subtitle)"
            cell.textLabel?.font = UIFont.preferredFont(forTextStyle: .subheadline)
            cell.detailTextLabel?.text = "\(row.amountText)  ·  \(row.dateText)"
            cell.detailTextLabel?.textColor = .systemGray
            cell.selectionStyle = .none
            return cell
        }
    }
}
