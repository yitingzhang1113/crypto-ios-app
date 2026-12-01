//
//  WatchlistViewController.swift
//  CryptoApp
//
//  Watchlist screen (VIPER view). Owns only presentation concerns: table
//  rendering, drag-to-reorder, swipe-to-remove, and the loading / empty /
//  offline-timestamp states. All data and formatting come from the presenter.
//

import Foundation
import UIKit

final class WatchlistViewController: UIViewController {

    var presenter: WatchlistPresenterInput!

    private var rows: [WatchlistRowViewState] = []

    private let tableView: UITableView = {
        let tableView = UITableView()
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.backgroundColor = .black
        tableView.separatorColor = UIColor.systemGray4.withAlphaComponent(0.2)
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 72
        tableView.register(WatchlistCell.self, forCellReuseIdentifier: WatchlistCell.reuseId)
        return tableView
    }()

    private let statusLabel: UILabel = {
        let label = UILabel()
        label.translatesAutoresizingMaskIntoConstraints = false
        label.textColor = .systemGray
        label.textAlignment = .center
        label.numberOfLines = 0
        label.font = UIFont.preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        label.isHidden = true
        return label
    }()

    private let spinner: UIActivityIndicatorView = {
        let spinner = UIActivityIndicatorView(style: .medium)
        spinner.translatesAutoresizingMaskIntoConstraints = false
        spinner.color = .white
        spinner.hidesWhenStopped = true
        return spinner
    }()

    /// Footer showing when the cached quotes were last refreshed.
    private let updatedLabel: UILabel = {
        let label = UILabel()
        label.textColor = .systemGray
        label.textAlignment = .center
        label.font = UIFont.preferredFont(forTextStyle: .caption1)
        label.adjustsFontForContentSizeCategory = true
        return label
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        navigationItem.rightBarButtonItem = editButtonItem
        configureLayout()
        presenter.viewDidLoad()
    }

    override func setEditing(_ editing: Bool, animated: Bool) {
        super.setEditing(editing, animated: animated)
        tableView.setEditing(editing, animated: animated)
    }

    private func configureLayout() {
        tableView.dataSource = self
        tableView.delegate = self

        let footer = UIView(frame: CGRect(x: 0, y: 0, width: 0, height: 32))
        updatedLabel.frame = footer.bounds
        updatedLabel.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        footer.addSubview(updatedLabel)
        tableView.tableFooterView = footer

        view.addSubview(tableView)
        view.addSubview(statusLabel)
        view.addSubview(spinner)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            statusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            statusLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            statusLabel.leadingAnchor.constraint(greaterThanOrEqualTo: view.leadingAnchor, constant: 32),
            statusLabel.trailingAnchor.constraint(lessThanOrEqualTo: view.trailingAnchor, constant: -32),

            spinner.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            spinner.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
    }

    private func orderedCoinIDs() -> [String] {
        rows.map { $0.coinID }
    }
}

// MARK: - WatchlistView

extension WatchlistViewController: WatchlistView {

    func render(_ state: WatchlistViewState) {
        switch state {
        case .loading:
            spinner.startAnimating()
            statusLabel.isHidden = true
            editButtonItem.isEnabled = false

        case .empty:
            spinner.stopAnimating()
            rows = []
            tableView.reloadData()
            updatedLabel.text = nil
            statusLabel.text = "No coins yet.\nTap the star on any coin to add it here."
            statusLabel.isHidden = false
            editButtonItem.isEnabled = false
            if isEditing { setEditing(false, animated: true) }

        case let .loaded(rows, updatedText):
            spinner.stopAnimating()
            statusLabel.isHidden = true
            editButtonItem.isEnabled = true
            self.rows = rows
            tableView.reloadData()
            updatedLabel.text = updatedText
        }
    }
}

// MARK: - UITableViewDataSource / Delegate

extension WatchlistViewController: UITableViewDataSource, UITableViewDelegate {

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: WatchlistCell.reuseId, for: indexPath) as! WatchlistCell
        cell.configure(with: rows[indexPath.row])
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        presenter.didSelect(coinID: rows[indexPath.row].coinID)
    }

    // Reordering

    func tableView(_ tableView: UITableView, canMoveRowAt indexPath: IndexPath) -> Bool { true }

    func tableView(_ tableView: UITableView, moveRowAt sourceIndexPath: IndexPath, to destinationIndexPath: IndexPath) {
        let moved = rows.remove(at: sourceIndexPath.row)
        rows.insert(moved, at: destinationIndexPath.row)
        presenter.didMoveRow(coinIDs: orderedCoinIDs())
    }

    // Removal

    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let coinID = rows[indexPath.row].coinID
        let remove = UIContextualAction(style: .destructive, title: "Remove") { [weak self] _, _, completion in
            self?.presenter.didTapRemove(coinID: coinID)
            completion(true)
        }
        return UISwipeActionsConfiguration(actions: [remove])
    }
}
