//
//  ReservationsViewModel.swift
//  Nesto
//

import Combine
import Foundation

// MARK: - ReservationsViewModelInterface

protocol ReservationsViewModelInterface: BaseViewModelProtocol {
    var state: ViewState<(active: [ReservationDetails], past: [ReservationDetails])> { get }
    var now: Date { get }
    /// İptal onayı beklenen rezervasyon.
    var pendingCancellation: ReservationDetails? { get set }
    var errorMessage: String? { get set }

    func canModify(_ details: ReservationDetails) -> Bool
    func canCheckIn(_ details: ReservationDetails) -> Bool

    func didTapCheckIn()
    func didTapSession(_ details: ReservationDetails)
    func didTapReschedule(_ details: ReservationDetails)
    func didTapVenue(_ details: ReservationDetails)
    func requestCancel(_ details: ReservationDetails)
    func confirmCancel()
    func delete(_ details: ReservationDetails)
    func didTapDiscover()
    func refresh() async
    func retry()
}

// MARK: - ReservationsViewModel

final class ReservationsViewModel: BaseViewModel<ReservationsRouter>, ReservationsViewModelInterface {

    // MARK: - Published Properties

    @Published private(set) var state: ViewState<(active: [ReservationDetails], past: [ReservationDetails])> = .loading
    @Published private(set) var now = Date()
    @Published var pendingCancellation: ReservationDetails?
    @Published var errorMessage: String?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        dependencies.reservationRepository.changes
            .sink { [weak self] in
                guard let self else { return }
                self.reload(showsLoading: false)
            }
            .store(in: &cancellables)
    }

    override func viewWillAppear() {
        // Gelinmeyen rezervasyonların durumu ekran her açıldığında yeniden hesaplanır.
        reload(showsLoading: state.value == nil)
    }

    // MARK: - Rules

    func canModify(_ details: ReservationDetails) -> Bool {
        ReservationRules.canModify(details.reservation, now: now)
    }

    func canCheckIn(_ details: ReservationDetails) -> Bool {
        ReservationRules.canCheckIn(details.reservation, now: now)
    }

    // MARK: - Actions

    func didTapCheckIn() {
        router.presentCheckIn()
    }

    func didTapSession(_ details: ReservationDetails) {
        router.presentDeskSession(reservationId: details.id)
    }

    func didTapReschedule(_ details: ReservationDetails) {
        router.showReschedule(details)
    }

    func didTapVenue(_ details: ReservationDetails) {
        router.showVenueDetail(venueId: details.reservation.venueId)
    }

    func requestCancel(_ details: ReservationDetails) {
        pendingCancellation = details
    }

    func confirmCancel() {
        guard let details = pendingCancellation else { return }
        pendingCancellation = nil
        let repository = dependencies.reservationRepository
        let scheduler = dependencies.reminderScheduler
        perform {
            try await repository.cancel(details.id, now: Date())
            scheduler.cancelReminders(for: details.id)
        }
    }

    func delete(_ details: ReservationDetails) {
        let repository = dependencies.reservationRepository
        perform {
            try await repository.delete(details.id)
        }
    }

    func didTapDiscover() {
        router.showDiscoverTab()
    }

    func refresh() async {
        await reload(showsLoading: false).value
    }

    func retry() {
        reload(showsLoading: true)
    }

    // MARK: - Helpers

    /// Değiştiren bir işlemi çalıştırır; liste `changes` aboneliğiyle kendiliğinden tazelenir.
    private func perform(_ operation: @escaping @MainActor () async throws -> Void) {
        Task { [weak self] in
            do {
                try await operation()
            } catch {
                self?.errorMessage = Self.message(for: error)
            }
        }
    }

    @discardableResult
    private func reload(showsLoading: Bool) -> Task<Void, Never> {
        now = Date()
        let now = self.now
        let repository = dependencies.reservationRepository
        return load(showsLoading: showsLoading, { try await repository.reservations(now: now) }) { [weak self] state in
            guard let self else { return }
            self.state = state.map { ReservationRules.split($0, now: now) }
            // Giriş açıldığında ya da süre bittiğinde butonlar kendiliğinden değişir.
            self.schedule(at: ReservationRules.nextChange(in: state.value ?? [], now: now)) { [weak self] in
                self?.reload(showsLoading: false)
            }
        }
    }
}
