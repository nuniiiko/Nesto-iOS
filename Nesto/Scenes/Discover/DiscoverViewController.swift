//
//  DiscoverViewController.swift
//  Nesto
//

import Combine
import UIKit

/// Keşfet ekranının UIKit tarafındaki taşıyıcısı.
///
/// Arama, sistemin `UISearchController`'ı ile navigation bar'a yerleşir; iOS 26'da
/// Liquid Glass arama alanını sistemden alır.
final class DiscoverViewController<ViewModel: DiscoverViewModelInterface>: BaseViewController<DiscoverView<ViewModel>, ViewModel> {

    // MARK: - Properties

    private let searchController = UISearchController(searchResultsController: nil)
    private lazy var searchRelay = SearchTextRelay { [weak self] text in
        guard let self else { return }
        self.viewModel.updateQuery(text)
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setupSearch()
    }

    // MARK: - Setup

    private func setupSearch() {
        searchController.searchResultsUpdater = searchRelay
        searchController.obscuresBackgroundDuringPresentation = false
        searchController.searchBar.placeholder = "Mekân ya da semt ara"
        searchController.searchBar.autocorrectionType = .no
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false
        definesPresentationContext = true

        // Filtreler temizlendiğinde arama çubuğu da boşalsın.
        viewModel.queryPublisher
            .sink { [weak self] query in
                guard let self, self.searchController.searchBar.text != query else { return }
                self.searchController.searchBar.text = query
            }
            .store(in: &cancellables)
    }
}

// MARK: - SearchTextRelay

/// Arama metnini closure ile ileten küçük yardımcı.
///
/// Generic bir controller'ı Objective-C protokolüne uydurmak yerine bu sınıf kullanılır.
final class SearchTextRelay: NSObject, UISearchResultsUpdating {

    private let onChange: (String) -> Void

    init(onChange: @escaping (String) -> Void) {
        self.onChange = onChange
    }

    func updateSearchResults(for searchController: UISearchController) {
        onChange(searchController.searchBar.text ?? "")
    }
}
