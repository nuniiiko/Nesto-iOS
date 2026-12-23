//
//  OwnerPanelViewModel.swift
//  Nesto
//

import Combine
import Foundation

// MARK: - OwnerPanelViewModelInterface

protocol OwnerPanelViewModelInterface: BaseViewModelProtocol {
    var state: ViewState<[OwnedVenue]> { get }
    var now: Date { get }
    var errorMessage: String? { get set }
    func didTapEdit(_ venue: OwnedVenue)
    func didConfirmDelete(_ venue: OwnedVenue)
    func refresh() async
    func retry()
}

// MARK: - OwnerPanelViewModel

/// İşletme sahibinin mekânları ve bugünkü rezervasyonları.
final class OwnerPanelViewModel: BaseViewModel<OwnerPanelRouter>, OwnerPanelViewModelInterface {

    // MARK: - Published Properties

    @Published private(set) var state: ViewState<[OwnedVenue]> = .loading
    @Published private(set) var now = Date()
    @Published var errorMessage: String?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        // Bir kullanıcı rezervasyon yaptığında, giriş yaptığında ya da erken bitirdiğinde liste tazelenir.
        dependencies.management.changes
            .sink { [weak self] in
                guard let self else { return }
                self.reload(showsLoading: false)
            }
            .store(in: &cancellables)
    }

    override func viewWillAppear() {
        reload(showsLoading: state.value == nil)
    }

    // MARK: - Actions

    func didTapEdit(_ venue: OwnedVenue) {
        router.presentEditVenue(venue.item)
    }

    func didConfirmDelete(_ venue: OwnedVenue) {
        let management = dependencies.management
        let authService = dependencies.authService
        Task { [weak self] in
            do {
                try await management.deleteVenue(venue.id)
                // Son firmasını silen hesap kullanıcıya döner; sekmeler buna göre yeniden kurulur.
                authService.refreshAccount()
            } catch {
                self?.errorMessage = Self.message(for: error)
            }
        }
    }

    func refresh() async {
        await reload(showsLoading: false).value
    }

    func retry() {
        reload(showsLoading: true)
    }

    // MARK: - Loading

    @discardableResult
    private func reload(showsLoading: Bool) -> Task<Void, Never> {
        now = Date()
        let now = now
        let management = dependencies.management
        return load(showsLoading: showsLoading, { try await management.ownedVenues(now: now) }) { [weak self] state in
            self?.state = state
        }
    }
}
