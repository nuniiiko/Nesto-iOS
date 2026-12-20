//
//  TablesViewModel.swift
//  Nesto
//

import Combine
import Foundation

// MARK: - TablesViewModelInterface

protocol TablesViewModelInterface: BaseViewModelProtocol {
    /// `loaded(nil)`: mekân bulunamadı.
    var state: ViewState<VenueSummary?> { get }
    var selectedTableId: String? { get }
    var features: Set<TableFeature> { get }

    /// Bu mekândaki masalarda bulunan özellikler; filtre yalnızca bunları gösterir.
    var availableFeatures: [TableFeature] { get }
    /// Filtreye uyan masalar; tercihlere uyanlar en üstte.
    var matchingTables: [VenueTable] { get }
    var selectedTable: VenueTable? { get }

    func isPreferred(_ table: VenueTable) -> Bool
    func isDimmed(_ table: VenueTable) -> Bool
    func select(_ table: VenueTable)
    func toggleFeature(_ feature: TableFeature)
    func clearFeatures()
    func didTapChooseTime()
    func retry()
}

// MARK: - TablesViewModel

final class TablesViewModel: BaseViewModel<TablesRouter>, TablesViewModelInterface {

    // MARK: - Published Properties

    @Published private(set) var state: ViewState<VenueSummary?> = .loading
    @Published private(set) var selectedTableId: String?
    @Published private(set) var features: Set<TableFeature>
    @Published private(set) var preferred: Set<TableFeature> = []

    // MARK: - Properties

    private let venueId: String

    // MARK: - Init

    init(router: TablesRouter, venueId: String, selectedTableId: String?, features: Set<TableFeature>) {
        self.venueId = venueId
        self.selectedTableId = selectedTableId
        self.features = features
        super.init(router: router)
    }

    // MARK: - Lifecycle

    override func viewWillAppear() {
        reload(showsLoading: state.value == nil)
    }

    // MARK: - Derived

    private var tables: [VenueTable] {
        (state.value ?? nil)?.tables ?? []
    }

    var availableFeatures: [TableFeature] {
        TableFeature.allCases.filter { feature in tables.contains { $0.features.contains(feature) } }
    }

    var matchingTables: [VenueTable] {
        tables
            .filter { $0.has(features) }
            .sorted { lhs, rhs in
                isPreferred(lhs) != isPreferred(rhs) ? isPreferred(lhs) : lhs.number < rhs.number
            }
    }

    var selectedTable: VenueTable? {
        tables.first { $0.id == selectedTableId }
    }

    func isPreferred(_ table: VenueTable) -> Bool {
        !preferred.isEmpty && table.has(preferred)
    }

    func isDimmed(_ table: VenueTable) -> Bool {
        !table.has(features)
    }

    // MARK: - Actions

    func select(_ table: VenueTable) {
        selectedTableId = table.id
    }

    func toggleFeature(_ feature: TableFeature) {
        features.formSymmetricDifference([feature])
    }

    func clearFeatures() {
        features = []
    }

    func didTapChooseTime() {
        guard let selectedTable else { return }
        router.showReserve(venueId: venueId, tableId: selectedTable.id)
    }

    func retry() {
        reload(showsLoading: true)
    }

    // MARK: - Loading

    private func reload(showsLoading: Bool) {
        let catalog = dependencies.catalog
        let profiles = dependencies.profileRepository
        let venueId = venueId
        load(showsLoading: showsLoading, { try await catalog.summary(venueId: venueId, now: Date()) }) { [weak self] state in
            self?.state = state
        }
        // Tercihler sıralamayı etkiler ama yüklenemezse ekranı engellemez.
        load(showsLoading: false, { try await profiles.profile() }) { [weak self] state in
            if let profile = state.value {
                self?.preferred = profile.preferredFeatures
            }
        }
    }
}
