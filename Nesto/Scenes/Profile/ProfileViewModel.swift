//
//  ProfileViewModel.swift
//  Nesto
//

import Combine
import Foundation

// MARK: - ProfileViewModelInterface

protocol ProfileViewModelInterface: BaseViewModelProtocol {
    var profile: ViewState<Profile> { get }
    var summary: StudySummary? { get }
    var reminders: ReminderAuthorization? { get }
    var usesSampleData: Bool { get }
    var errorMessage: String? { get set }

    func togglePreference(_ feature: TableFeature)
    func saveName(_ name: String)
    func didTapReminders()
    func retry()
}

// MARK: - ProfileViewModel

final class ProfileViewModel: BaseViewModel<ProfileRouter>, ProfileViewModelInterface {

    // MARK: - Published Properties

    @Published private(set) var profile: ViewState<Profile> = .loading
    @Published private(set) var summary: StudySummary?
    @Published private(set) var reminders: ReminderAuthorization?
    @Published var errorMessage: String?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        dependencies.profileRepository.changes
            .sink { [weak self] in
                guard let self else { return }
                self.loadProfile(showsLoading: false)
            }
            .store(in: &cancellables)
    }

    override func viewWillAppear() {
        loadProfile(showsLoading: profile.value == nil)
        loadSummary()
        loadReminderStatus()
    }

    // MARK: - Actions

    func togglePreference(_ feature: TableFeature) {
        guard var features = profile.value?.preferredFeatures else { return }
        features.formSymmetricDifference([feature])
        let repository = dependencies.profileRepository
        perform { try await repository.updatePreferredFeatures(features) }
    }

    func saveName(_ name: String) {
        let repository = dependencies.profileRepository
        perform { try await repository.updateFullName(name) }
    }

    func didTapReminders() {
        switch reminders {
        case .notDetermined:
            let scheduler = dependencies.reminderScheduler
            Task { [weak self] in
                _ = await scheduler.requestAuthorizationIfNeeded()
                self?.loadReminderStatus()
            }
        case .denied:
            router.openSystemSettings()
        case .allowed, nil:
            break
        }
    }

    func retry() {
        loadProfile(showsLoading: true)
    }

    // MARK: - Loading

    private func loadProfile(showsLoading: Bool) {
        let repository = dependencies.profileRepository
        load(showsLoading: showsLoading, { try await repository.profile() }) { [weak self] state in
            self?.profile = state
        }
    }

    private func loadSummary() {
        let repository = dependencies.reservationRepository
        load({ try await repository.reservations(now: Date()) }) { [weak self] state in
            if let reservations = state.value {
                self?.summary = StudySummary(reservations: reservations)
            }
        }
    }

    private func loadReminderStatus() {
        let scheduler = dependencies.reminderScheduler
        Task { [weak self] in
            self?.reminders = await scheduler.authorization()
        }
    }

    private func perform(_ operation: @escaping @MainActor () async throws -> Void) {
        Task { [weak self] in
            do {
                try await operation()
            } catch {
                self?.errorMessage = Self.message(for: error)
            }
        }
    }
}
