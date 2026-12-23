//
//  AdminPanelViewModel.swift
//  Nesto
//

import Combine
import Foundation

// MARK: - AdminPanelViewModelInterface

protocol AdminPanelViewModelInterface: BaseViewModelProtocol {
    var state: ViewState<[ManagedVenue]> { get }
    var errorMessage: String? { get set }
    func didTapAddVenue()
    func assignOwner(email: String, to venue: ManagedVenue)
    func didTapEdit(_ venue: ManagedVenue)
    func didConfirmDelete(_ venue: ManagedVenue)
    func retry()
}

// MARK: - AdminPanelViewModel

/// Yöneticinin mekân (firma) listesi: firma ekleme, düzenleme, silme ve sahip atama.
final class AdminPanelViewModel: BaseViewModel<AdminPanelRouter>, AdminPanelViewModelInterface {

    // MARK: - Published Properties

    @Published private(set) var state: ViewState<[ManagedVenue]> = .loading
    @Published var errorMessage: String?

    // MARK: - Lifecycle

    override func viewDidLoad() {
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

    func didTapAddVenue() {
        router.presentAddVenue()
    }

    func assignOwner(email: String, to venue: ManagedVenue) {
        let management = dependencies.management
        Task { [weak self] in
            do {
                try await management.assignOwner(email: email, to: venue.id)
            } catch {
                self?.errorMessage = Self.message(for: error)
            }
        }
    }

    func didTapEdit(_ venue: ManagedVenue) {
        router.presentEditVenue(venue.item)
    }

    func didConfirmDelete(_ venue: ManagedVenue) {
        let management = dependencies.management
        Task { [weak self] in
            do {
                try await management.deleteVenue(venue.id, now: Date())
            } catch {
                self?.errorMessage = Self.message(for: error)
            }
        }
    }

    func retry() {
        reload(showsLoading: true)
    }

    // MARK: - Loading

    private func reload(showsLoading: Bool) {
        let management = dependencies.management
        load(showsLoading: showsLoading, { try await management.managedVenues() }) { [weak self] state in
            self?.state = state
        }
    }
}
