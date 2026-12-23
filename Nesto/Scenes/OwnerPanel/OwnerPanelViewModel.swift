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
    func refresh() async
    func retry()
}

// MARK: - OwnerPanelViewModel

/// İşletme sahibinin mekânları ve bugünkü rezervasyonları.
final class OwnerPanelViewModel: BaseViewModel<OwnerPanelRouter>, OwnerPanelViewModelInterface {

    // MARK: - Published Properties

    @Published private(set) var state: ViewState<[OwnedVenue]> = .loading
    @Published private(set) var now = Date()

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
