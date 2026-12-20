//
//  DiscoverViewModel.swift
//  Nesto
//

import Combine
import Foundation

// MARK: - DiscoverViewModelInterface

protocol DiscoverViewModelInterface: BaseViewModelProtocol {
    var filter: VenueFilter { get }
    var state: ViewState<[VenueSummary]> { get }
    /// Filtreye uyan mekânlar.
    var results: [VenueSummary] { get }
    /// Arama çubuğunun metnini view model'le eşitlemek için.
    var queryPublisher: AnyPublisher<String, Never> { get }

    func updateQuery(_ query: String)
    func toggleType(_ type: VenueType)
    func toggleFeature(_ feature: TableFeature)
    func clearFilters()
    func didSelectVenue(_ summary: VenueSummary)
    func retry()
}

// MARK: - DiscoverViewModel

final class DiscoverViewModel: BaseViewModel<DiscoverRouter>, DiscoverViewModelInterface, DiscoverModuleInput {

    // MARK: - Published Properties

    @Published private(set) var filter = VenueFilter.empty
    @Published private(set) var state: ViewState<[VenueSummary]> = .loading

    // MARK: - Derived

    var results: [VenueSummary] {
        filter.apply(to: state.value ?? [])
    }

    var queryPublisher: AnyPublisher<String, Never> {
        $filter.map(\.query).removeDuplicates().eraseToAnyPublisher()
    }

    // MARK: - Lifecycle

    override func viewWillAppear() {
        // Doluluk dakikalar içinde değişir; ekran her açıldığında sessizce tazelenir.
        reload(showsLoading: state.value == nil)
    }

    // MARK: - DiscoverModuleInput

    /// Ana sayfadan yeni bir özellikle gelindiğinde filtre ona göre sıfırlanır.
    func apply(features: Set<TableFeature>) {
        filter = VenueFilter(features: features)
    }

    // MARK: - Actions

    func updateQuery(_ query: String) {
        filter.query = query
    }

    func toggleType(_ type: VenueType) {
        filter.type = filter.type == type ? nil : type
    }

    func toggleFeature(_ feature: TableFeature) {
        filter.features.formSymmetricDifference([feature])
    }

    func clearFilters() {
        filter = .empty
    }

    func didSelectVenue(_ summary: VenueSummary) {
        router.showVenueDetail(venueId: summary.id, features: filter.features)
    }

    func retry() {
        reload(showsLoading: true)
    }

    // MARK: - Loading

    private func reload(showsLoading: Bool) {
        let catalog = dependencies.catalog
        load(showsLoading: showsLoading, { try await catalog.summaries(now: Date()) }) { [weak self] state in
            self?.state = state
        }
    }
}
