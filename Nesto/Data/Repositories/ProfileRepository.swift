//
//  ProfileRepository.swift
//  Nesto
//

import Combine
import Foundation
import SwiftData

// MARK: - ProfileRepositoryProtocol

protocol ProfileRepositoryProtocol: AnyObject {
    var changes: AnyPublisher<Void, Never> { get }

    func profile() async throws -> Profile
    func updatePreferredFeatures(_ features: Set<TableFeature>) async throws
    func updateFullName(_ fullName: String) async throws
}

// MARK: - SwiftDataProfileRepository

/// Profili cihazda SwiftData ile saklar. Giriş sistemi gelene kadar tek bir yerel profil vardır.
final class SwiftDataProfileRepository: ProfileRepositoryProtocol {

    // MARK: - Properties

    private let context: ModelContext
    private let changeSubject = PassthroughSubject<Void, Never>()

    var changes: AnyPublisher<Void, Never> {
        changeSubject.eraseToAnyPublisher()
    }

    // MARK: - Init

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: - ProfileRepositoryProtocol

    func profile() async throws -> Profile {
        try record().profile
    }

    func updatePreferredFeatures(_ features: Set<TableFeature>) async throws {
        try record().preferredFeaturesRaw = TableFeature.ordered(features).map(\.rawValue)
        try saveAndNotify()
    }

    func updateFullName(_ fullName: String) async throws {
        let trimmed = fullName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        try record().fullName = trimmed
        try saveAndNotify()
    }

    // MARK: - Helpers

    /// Profil yoksa boş bir profil oluşturulur; ekranlar `nil` ile uğraşmaz.
    private func record() throws -> ProfileRecord {
        if let existing = try context.fetch(FetchDescriptor<ProfileRecord>()).first {
            return existing
        }
        let created = ProfileRecord(profile: Profile(fullName: "Nesto kullanıcısı", email: "", preferredFeatures: []))
        context.insert(created)
        return created
    }

    private func saveAndNotify() throws {
        try context.save()
        changeSubject.send()
    }
}
