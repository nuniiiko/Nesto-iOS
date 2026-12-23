//
//  HomeViewModel.swift
//  Nesto
//

import Combine
import Foundation

// MARK: - HomeViewModelInterface

/// Ana sayfanın view model'den görebileceği sözleşme.
protocol HomeViewModelInterface: BaseViewModelProtocol {
    var greeting: String { get }
    var now: Date { get }
    var usesSampleData: Bool { get }

    /// `loaded(nil)`: ayrılmış masa yok.
    var nextReservation: ViewState<ReservationDetails?> { get }
    var venues: ViewState<[VenueSummary]> { get }
    var weather: ViewState<WeatherSnapshot> { get }

    /// Öne çıkan mekân: açık olanlar arasında en çok boş masası olan.
    var featured: VenueSummary? { get }
    var otherVenues: [VenueSummary] { get }
    var canCheckInNow: Bool { get }

    func didTapNextDesk()
    func didSelectVenue(_ summary: VenueSummary)
    func didSelectTable(_ table: VenueTable, in summary: VenueSummary)
    func didTapExploreAll()
    func didSelectFeature(_ feature: TableFeature)
    func didTapWeatherAdvice(_ features: Set<TableFeature>)
    func retryVenues()
    func retryWeather()
}

// MARK: - HomeViewModel

final class HomeViewModel: BaseViewModel<HomeRouter>, HomeViewModelInterface {

    // MARK: - Published Properties

    @Published private(set) var now = Date()
    @Published private(set) var nextReservation: ViewState<ReservationDetails?> = .loading
    @Published private(set) var venues: ViewState<[VenueSummary]> = .loading
    @Published private(set) var weather: ViewState<WeatherSnapshot> = .loading

    // MARK: - Lifecycle

    override func viewDidLoad() {
        // Başka bir ekranda rezervasyon yapılınca ana sayfadaki lamba da yansın.
        dependencies.reservationRepository.changes
            .sink { [weak self] in
                guard let self else { return }
                self.refresh(showsLoading: false)
            }
            .store(in: &cancellables)
        loadWeather()
    }

    override func viewWillAppear() {
        refresh(showsLoading: venues.value == nil)
    }

    // MARK: - Derived

    var greeting: String {
        switch Calendar.current.component(.hour, from: now) {
        case ..<6: return "İyi geceler"
        case ..<12: return "Günaydın"
        case ..<18: return "İyi günler"
        default: return "İyi akşamlar"
        }
    }

    var featured: VenueSummary? {
        venues.value?.max { score($0) < score($1) }
    }

    var otherVenues: [VenueSummary] {
        venues.value?.filter { $0.id != featured?.id } ?? []
    }

    var canCheckInNow: Bool {
        guard let reservation = nextReservation.value ?? nil else { return false }
        return ReservationRules.canCheckIn(reservation.reservation, now: now)
    }

    // MARK: - Actions

    func didTapNextDesk() {
        if canCheckInNow {
            router.presentCheckIn()
        } else if let reservation = nextReservation.value ?? nil, reservation.status == .checkedIn {
            router.presentDeskSession(reservationId: reservation.id)
        } else if nextReservation.value ?? nil != nil {
            router.showReservationsTab()
        } else {
            router.showDiscoverTab()
        }
    }

    func didSelectVenue(_ summary: VenueSummary) {
        router.showVenueDetail(venueId: summary.id)
    }

    func didSelectTable(_ table: VenueTable, in summary: VenueSummary) {
        router.showTables(venueId: summary.id, venueName: summary.venue.name, tableId: table.id)
    }

    func didTapExploreAll() {
        router.showDiscoverTab()
    }

    func didSelectFeature(_ feature: TableFeature) {
        router.showDiscoverTab(features: [feature])
    }

    func didTapWeatherAdvice(_ features: Set<TableFeature>) {
        router.showDiscoverTab(features: features)
    }

    func retryVenues() {
        refresh(showsLoading: true)
    }

    func retryWeather() {
        loadWeather()
    }

    // MARK: - Loading

    private func refresh(showsLoading: Bool) {
        now = Date()
        let now = self.now
        let catalog = dependencies.catalog
        let reservations = dependencies.reservationRepository

        load(showsLoading: showsLoading, { try await catalog.summaries(now: now) }) { [weak self] state in
            self?.venues = state
        }
        load(showsLoading: showsLoading, { try await reservations.reservations(now: now) }) { [weak self] state in
            guard let self else { return }
            self.nextReservation = state.map { ReservationRules.split($0, now: now).active.first }
            // Sayaç bir eşiği geçince (giriş açıldı, süre bitti) masa kartı da güncellenir.
            self.schedule(at: ReservationRules.nextChange(in: state.value ?? [], now: now)) { [weak self] in
                self?.refresh(showsLoading: false)
            }
        }
    }

    private func loadWeather() {
        let service = dependencies.weatherService
        load({ try await service.currentWeather(at: .istanbul) }) { [weak self] state in
            self?.weather = state
        }
    }

    /// Açık mekân her zaman kapalıdan önce gelir; sonra boş masa sayısına bakılır.
    private func score(_ summary: VenueSummary) -> Int {
        (summary.isOpen ? 100 : 0) + summary.tableCount().free
    }
}
