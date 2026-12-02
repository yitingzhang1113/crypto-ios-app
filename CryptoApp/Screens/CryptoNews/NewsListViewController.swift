//
//  NewsListViewController.swift
//  CryptoApp
//
//  Created by Serkan on 6.05.2022.
//

import Foundation
import UIKit
import RxSwift
import RxCocoa
import SafariServices

class NewsListViewController: UIViewController, UIScrollViewDelegate {
    
    var newsTableView: UITableView = {
        let tblView = UITableView()
        tblView.backgroundColor = .black
        tblView.register(NewsListCell.self, forCellReuseIdentifier: NewsListCell.reusId)
        tblView.rowHeight = 100
        return tblView
    }()
    
    let activityIndicatorView = UIActivityIndicatorView()
    private let disposeBag = DisposeBag()
    let viewModel = NewsListViewModel()

    private let errorMessageLabel: UILabel = {
        let label = UILabel()
        label.textColor = .systemGray
        label.textAlignment = .center
        label.numberOfLines = 0
        label.font = UIFont.preferredFont(forTextStyle: .body)
        label.adjustsFontForContentSizeCategory = true
        return label
    }()

    private let retryButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Retry", for: .normal)
        button.titleLabel?.font = UIFont.preferredFont(forTextStyle: .headline)
        button.tintColor = .white
        button.backgroundColor = .systemGray
        button.layer.cornerRadius = 8
        button.contentEdgeInsets = UIEdgeInsets(top: 8, left: 20, bottom: 8, right: 20)
        return button
    }()

    /// Shown behind the table (so it's only visible when the list is empty) as
    /// a recoverable error state.
    private lazy var errorStatusView: UIView = {
        let stack = UIStackView(arrangedSubviews: [errorMessageLabel, retryButton])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false

        let container = UIView()
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: container.centerYAnchor),
            stack.leadingAnchor.constraint(greaterThanOrEqualTo: container.leadingAnchor, constant: 32),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: container.trailingAnchor, constant: -32),
        ])
        return container
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        configurTablView()
        setupBindingNews()
        view.addSubview(activityIndicatorView)
    }

    private func configurTablView(){
        view.addSubview(newsTableView)
        newsTableView.frame = view.bounds
        errorStatusView.isHidden = true
        newsTableView.backgroundView = errorStatusView
        retryButton.addTarget(self, action: #selector(didTapRetry), for: .touchUpInside)
    }

    @objc private func didTapRetry() {
        errorStatusView.isHidden = true
        viewModel.loadPageTrigger.onNext(())
    }
    
    func setupBindingNews(){
        viewModel.loading.asObservable()
            .observe(on: MainScheduler.instance)
            .bind(to: activityIndicatorView.rx.isAnimating)
            .disposed(by: disposeBag)

        viewModel.cryptoNews.bind(to: newsTableView.rx.items(cellIdentifier: NewsListCell.reusId, cellType: NewsListCell.self)) { index, item, cell in
            cell.newsImageView.setImage(imageUrl: item.urlToImage)
            cell.newsTitle.text = item.title
            cell.newsDate.text = item.publishedAt.convertToMonthYearFormat()
        }.disposed(by: disposeBag)

        // Clear the error state once any news is present.
        viewModel.cryptoNews
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] items in
                if !items.isEmpty { self?.errorStatusView.isHidden = true }
            })
            .disposed(by: disposeBag)

        // Recoverable error state (kept out of the items stream). Visible only
        // when the list is empty, since it sits behind the table.
        viewModel.errorMessage
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] message in
                self?.errorMessageLabel.text = message
                self?.errorStatusView.isHidden = false
            })
            .disposed(by: disposeBag)

        newsTableView.rx.modelSelected(CryptoNewsPresentation.self)
            .subscribe(onNext: { [weak self] news in
                guard let self = self, let url = URL(string: news.url) else { return }
                let safariVC = SFSafariViewController(url: url)
                safariVC.preferredBarTintColor = .black
                safariVC.preferredControlTintColor = .white
                self.present(safariVC, animated: true)
            }).disposed(by: disposeBag)
        
        newsTableView.rx.setDelegate(self).disposed(by: disposeBag)
        
        newsTableView.rx.reachedBottom
            .bind(to: viewModel.loadNextPageTrigger)
            .disposed(by: disposeBag)

        // Trigger the initial load last, so the error/items subscriptions above
        // are attached first (errorMessage is a non-replaying relay).
        viewModel.loadPageTrigger.onNext(())
    }
}
