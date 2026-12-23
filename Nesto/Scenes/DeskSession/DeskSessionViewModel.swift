//
//  DeskSessionViewModel.swift
//  Nesto
//

import Combine
import Foundation

// MARK: - DeskSessionViewModelInterface

protocol DeskSessionViewModelInterface: BaseViewModelProtocol {
    var session: ViewState<ReservationDetails> { get }
    /// Erken bitirme onayı beklenirken gösterilecek kalan süre ve ceza.
    var pendingQuote: EarlyLeaveQuote? { get set }
    var isEnding: Bool { get }
    var errorMessage: String? { get set }

    func didTapEnd()
    func confirmEnd()
    func didTapClose()
    func retry()
}

// MARK: - DeskSessionViewModel

final class DeskSessionViewModel: BaseViewModel<DeskSessionRouter>, DeskSessionViewModelInterface {

    // MARK: - Published Properties

    @Published private(set) var session: ViewState<ReservationDetails> = .loading
    @Published var pendingQuote: EarlyLeaveQuote?
    @Published private(set) var isEnding = false
    @Published var errorMessage: String?

    // MARK: - Properties

    private let reservationId: String

    // MARK: - Init

    init(router: DeskSessionRouter, reservationId: String) {
        self.reservationId = reservationId
        super.init(router: router)
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        reload(showsLoading: true)
    }

    // MARK: - Actions

    /// Ceza, kullanıcı karar vermeden önce hesaplanıp onay penceresinde gösterilir.
    func didTapEnd() {
        guard let reservation = session.value?.reservation else { return }
        let now = Date()
        guard ReservationRules.canEndSession(reservation, now: now) else {
            reload(showsLoading: false)
            return
        }
        pendingQuote = EarlyLeavePolicy.quote(for: reservation, at: now)
    }

    func confirmEnd() {
        guard !isEnding else { return }
        pendingQuote = nil
        isEnding = true
        let repository = dependencies.reservationRepository
        let reservationId = reservationId
        Task { [weak self] in
            do {
                let ended = try await repository.endSession(reservationId, at: Date())
                self?.session = .loaded(ended)
            } catch {
                self?.errorMessage = Self.message(for: error)
                // Onay beklenirken süre dolmuş olabilir; ekran güncel duruma döner.
                self?.reload(showsLoading: false)
            }
            self?.isEnding = false
        }
    }

    func didTapClose() {
        router.close()
    }

    func retry() {
        reload(showsLoading: true)
    }

    // MARK: - Loading

    private func reload(showsLoading: Bool) {
        let now = Date()
        let repository = dependencies.reservationRepository
        let reservationId = reservationId
        load(showsLoading: showsLoading, {
            guard let details = try await repository.reservations(now: now).first(where: { $0.id == reservationId }) else {
                throw RepositoryError.notFound
            }
            return details
        }) { [weak self] state in
            guard let self else { return }
            self.session = state
            // Süre dolduğunda ekran kendiliğinden "tamamlandı" durumuna geçer.
            if let details = state.value {
                self.schedule(at: ReservationRules.nextChange(in: [details], now: now)) { [weak self] in
                    self?.pendingQuote = nil
                    self?.reload(showsLoading: false)
                }
            }
        }
    }
}
