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
}

// MARK: - SwiftDataProfileRepository

/// Oturum açmış hesabın profilini SwiftData'dan okur.
///
/// Ad ve e-posta hesaptan, masa tercihleri hesaba bağlı profil kaydından gelir.
final class SwiftDataProfileRepository: ProfileRepositoryProtocol {

    // MARK: - Properties

    private let context: ModelContext
    private let session: SessionStore
    private let changeSubject = PassthroughSubject<Void, Never>()

    var changes: AnyPublisher<Void, Never> {
        changeSubject.eraseToAnyPublisher()
    }

    // MARK: - Init

    init(context: ModelContext, session: SessionStore) {
        self.context = context
        self.session = session
    }

    // MARK: - ProfileRepositoryProtocol

    func profile() async throws -> Profile {
        let accountId = try currentAccountId()
        var descriptor = FetchDescriptor<AccountRecord>(predicate: #Predicate { $0.id == accountId })
        descriptor.fetchLimit = 1
        guard let account = try context.fetch(descriptor).first?.account else {
            throw AuthError.notSignedIn
        }
        return Profile(account: account, preferredFeatures: try record(for: accountId).preferredFeatures)
    }

    func updatePreferredFeatures(_ features: Set<TableFeature>) async throws {
        try record(for: currentAccountId()).preferredFeatures = features
        try context.save()
        changeSubject.send()
    }

    // MARK: - Helpers

    private func currentAccountId() throws -> String {
        guard let accountId = session.accountId else { throw AuthError.notSignedIn }
        return accountId
    }

    /// Tercih kaydı yoksa boş bir kayıt açılır; ekranlar `nil` ile uğraşmaz.
    private func record(for accountId: String) throws -> ProfileRecord {
        var descriptor = FetchDescriptor<ProfileRecord>(predicate: #Predicate { $0.accountId == accountId })
        descriptor.fetchLimit = 1
        if let existing = try context.fetch(descriptor).first {
            return existing
        }
        let created = ProfileRecord(accountId: accountId, preferredFeatures: [])
        context.insert(created)
        return created
    }
}
