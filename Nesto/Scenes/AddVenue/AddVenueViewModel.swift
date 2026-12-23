//
//  AddVenueViewModel.swift
//  Nesto
//

import Combine
import Foundation

// MARK: - AddVenueViewModelInterface

protocol AddVenueViewModelInterface: BaseViewModelProtocol {
    var draft: VenueDraft { get set }
    /// Düzenlemede masalar ve sahip bölümü gösterilmez.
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

    var validationMessage: String? { draft.validationError }

    // MARK: - Properties

    /// Düzenlenen firmanın kimliği; yeni firma eklenirken `nil`.
    private let editedVenueId: String?

    var isEditing: Bool { editedVenueId != nil }

    // MARK: - Init

    init(router: AddVenueRouter, editing item: VenueWithTables? = nil) {
        draft = item.map { VenueDraft(editing: $0) } ?? VenueDraft()
        editedVenueId = item?.venue.id
        super.init(router: router)
    }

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
        let editedVenueId = editedVenueId
        let management = dependencies.management
        Task { [weak self] in
            do {
                if let editedVenueId {
                    try await management.updateVenue(editedVenueId, with: draft)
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
