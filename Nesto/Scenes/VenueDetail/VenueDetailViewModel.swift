//
//  VenueDetailViewModel.swift
//  Nesto
//

import Combine
import Foundation
import UIKit

// MARK: - VenueDetailViewModelInterface

protocol VenueDetailViewModelInterface: BaseViewModelProtocol {
    /// `loaded(nil)`: mekân bulunamadı.
    var state: ViewState<VenueSummary?> { get }
    var weather: ViewState<WeatherSnapshot> { get }
    var checkInQRCode: UIImage? { get }
    var usesSampleData: Bool { get }

    /// Masalarda bulunan her özellik ve kaç masada olduğu.
    func featureCounts(in summary: VenueSummary) -> [(feature: TableFeature, count: Int)]

    func didSelectTable(_ table: VenueTable)
    func didTapChooseTable()
    func retry()
    func retryWeather()
}

// MARK: - VenueDetailViewModel

final class VenueDetailViewModel: BaseViewModel<VenueDetailRouter>, VenueDetailViewModelInterface {

    // MARK: - Published Properties

    @Published private(set) var state: ViewState<VenueSummary?> = .loading
    @Published private(set) var weather: ViewState<WeatherSnapshot> = .loading
    @Published private(set) var checkInQRCode: UIImage?

    // MARK: - Properties

    private let venueId: String
    /// Keşfet ekranından gelen filtre; masa seçiminde korunur.
    private let features: Set<TableFeature>

    // MARK: - Init

    init(router: VenueDetailRouter, venueId: String, features: Set<TableFeature>) {
        self.venueId = venueId
        self.features = features
        super.init(router: router)
    }

    // MARK: - Lifecycle

    override func viewWillAppear() {
        reload(showsLoading: state.value == nil)
    }

    // MARK: - VenueDetailViewModelInterface

    func featureCounts(in summary: VenueSummary) -> [(feature: TableFeature, count: Int)] {
        TableFeature.allCases.compactMap { feature in
            let count = summary.tables.filter { $0.features.contains(feature) }.count
            return count > 0 ? (feature, count) : nil
        }
    }

    func didSelectTable(_ table: VenueTable) {
        guard let summary = state.value ?? nil else { return }
        router.showTables(venueId: venueId, venueName: summary.venue.name, tableId: table.id, features: features)
    }

    func didTapChooseTable() {
        guard let summary = state.value ?? nil else { return }
        router.showTables(venueId: venueId, venueName: summary.venue.name, features: features)
    }

    func retry() {
        reload(showsLoading: true)
    }

    func retryWeather() {
        guard let venue = state.value??.venue else { return }
        loadWeather(for: venue)
    }

    // MARK: - Loading

    private func reload(showsLoading: Bool) {
        let catalog = dependencies.catalog
        let venueId = venueId
        load(showsLoading: showsLoading, { try await catalog.summary(venueId: venueId, now: Date()) }) { [weak self] state in
            guard let self else { return }
            let isFirstLoad = self.state.value == nil
            self.state = state
            if isFirstLoad, let venue = state.value??.venue {
                self.checkInQRCode = QRCodeGenerator.image(for: VenueCheckInCode.payload(for: venue))
                self.loadWeather(for: venue)
            }
        }
    }

    private func loadWeather(for venue: Venue) {
        let service = dependencies.weatherService
        load({ try await service.currentWeather(at: venue.coordinate) }) { [weak self] state in
            self?.weather = state
        }
    }
}
