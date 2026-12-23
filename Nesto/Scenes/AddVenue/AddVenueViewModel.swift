//
//  AddVenueViewModel.swift
//  Nesto
//

import Combine
import Foundation

// MARK: - AddVenueViewModelInterface

protocol AddVenueViewModelInterface: BaseViewModelProtocol {
    var draft: VenueDraft { get set }
    /// Düzenlemede masalar ve sahip değişmez; form bu bölümleri göstermez.
    var isEditing: Bool { get }
    var isSaving: Bool { get }
    var errorMessage: String? { get set }
    /// Formdaki ilk eksik; `nil` ise kaydedilebilir.
    var validationMessage: String? { get }
    func isFeatureOn(_ feature: TableFeature) -> Bool
    func toggleFeature(_ feature: TableFeature)
    func didTapSave()
    func didTapClose()
}

// MARK: - AddVenueViewModel

final class AddVenueViewModel: BaseViewModel<AddVenueRouter>, AddVenueViewModelInterface {

    // MARK: - Published Properties

    @Published var draft: VenueDraft
    @Published private(set) var isSaving = false
    @Published var errorMessage: String?

    /// Düzenlenen mekânın kimliği; yeni firma eklenirken `nil`.
    private let editingVenueId: String?
    var isEditing: Bool { editingVenueId != nil }

    // MARK: - Init

    init(router: AddVenueRouter, editing: VenueWithTables? = nil) {
        draft = editing.map(VenueDraft.init(editing:)) ?? VenueDraft()
        editingVenueId = editing?.venue.id
        super.init(router: router)
    }

    var validationMessage: String? { draft.validationError }

    // MARK: - Actions

    func isFeatureOn(_ feature: TableFeature) -> Bool {
        draft.features.contains(feature)
    }

    func toggleFeature(_ feature: TableFeature) {
        draft.features.formSymmetricDifference([feature])
    }

    func didTapSave() {
        guard !isSaving, validationMessage == nil else { return }
        isSaving = true
        let draft = draft
        let editingVenueId = editingVenueId
        let management = dependencies.management
        Task { [weak self] in
            do {
                if let editingVenueId {
                    _ = try await management.updateVenue(editingVenueId, with: draft)
                } else {
                    _ = try await management.addVenue(draft)
                }
                self?.router.close()
            } catch {
                self?.errorMessage = Self.message(for: error)
            }
            self?.isSaving = false
        }
    }

    func didTapClose() {
        router.close()
    }
}
