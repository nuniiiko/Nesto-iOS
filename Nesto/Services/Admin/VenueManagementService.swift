//
//  VenueManagementService.swift
//  Nesto
//

import Combine
import Foundation

// MARK: - ManagementError

enum ManagementError: Error, Equatable {
    /// Hesabın bu işlem için yetkisi yok.
    case notAuthorized
    case invalidDraft(String)
    case ownerNotFound
    case venueNotFound
}

extension ManagementError: LocalizedError {

    var errorDescription: String? {
        switch self {
        case .notAuthorized: return "Bu işlem için yetkin yok."
        case .invalidDraft(let message): return message
        case .ownerNotFound: return "Bu e-postayla kayıtlı bir hesap yok. Sahip önce uygulamada hesap açmalı."
        case .venueNotFound: return "Mekân bulunamadı."
        }
    }
}

// MARK: - Models

/// Yönetici panelindeki mekân satırı.
struct ManagedVenue: Identifiable, Hashable {
    let item: VenueWithTables
    let ownerEmail: String?

    var id: String { item.venue.id }
}

/// İşletme panelindeki mekân: bugünkü rezervasyonlarıyla.
struct OwnedVenue: Identifiable, Hashable {
    let item: VenueWithTables
    /// Mekânın yerel takvimine göre bugünkü, iptal edilmemiş rezervasyonlar (başlangıca göre sıralı).
    let today: [ReservationDetails]

    var id: String { item.venue.id }

    /// Şu an masasında oturan (giriş yapmış) rezervasyon sayısı.
    var seatedCount: Int { today.filter { $0.status == .checkedIn }.count }
}

// MARK: - VenueManagementServiceProtocol

/// Yönetici ve işletme sahibi işlemleri. Yetki her işlemde burada denetlenir;
/// ekran atlatılsa bile kullanıcı rolündeki bir hesap mekân ekleyemez.
protocol VenueManagementServiceProtocol: AnyObject {
    /// Mekânlar ya da rezervasyonlar değiştiğinde yayın yapar.
    var changes: AnyPublisher<Void, Never> { get }
    func currentRole() -> AccountRole?
    func managedVenues() async throws -> [ManagedVenue]
    func addVenue(_ draft: VenueDraft) async throws -> VenueWithTables
    func assignOwner(email: String, to venueId: String) async throws
    func ownedVenues(now: Date) async throws -> [OwnedVenue]
}

// MARK: - VenueManagementService

final class VenueManagementService: VenueManagementServiceProtocol {

    // MARK: - Properties

    private let accounts: AccountRepositoryProtocol
    private let venues: VenueStoreProtocol
    private let reservations: ReservationRepositoryProtocol
    private let session: SessionStore

    var changes: AnyPublisher<Void, Never> {
        venues.changes.merge(with: reservations.changes).eraseToAnyPublisher()
    }

    // MARK: - Init

    init(
        accounts: AccountRepositoryProtocol,
        venues: VenueStoreProtocol,
        reservations: ReservationRepositoryProtocol,
        session: SessionStore
    ) {
        self.accounts = accounts
        self.venues = venues
        self.reservations = reservations
        self.session = session
    }

    // MARK: - VenueManagementServiceProtocol

    func currentRole() -> AccountRole? {
        try? currentAccount().role
    }

    func managedVenues() async throws -> [ManagedVenue] {
        _ = try requireRole([.admin])
        return try venues.allVenues().map { item in
            let ownerEmail = try venues.ownerId(of: item.venue.id).flatMap { try accounts.account(id: $0)?.email }
            return ManagedVenue(item: item, ownerEmail: ownerEmail)
        }
    }

    func addVenue(_ draft: VenueDraft) async throws -> VenueWithTables {
        _ = try requireRole([.admin])
        if let message = draft.validationError {
            throw ManagementError.invalidDraft(message)
        }
        let owner = try ownerAccount(for: draft.ownerEmail)
        let existing = try venues.allVenues()
        let item = VenueFactory.make(
            from: draft,
            existingIds: Set(existing.map(\.venue.id)),
            existingCodes: Set(existing.map(\.venue.checkInCode))
        )
        try venues.insert(item, ownerAccountId: owner?.id)
        if let owner {
            try promoteToOwner(owner)
        }
        return item
    }

    func assignOwner(email: String, to venueId: String) async throws {
        _ = try requireRole([.admin])
        guard let owner = try ownerAccount(for: email) else { throw ManagementError.ownerNotFound }
        try venues.setOwner(owner.id, of: venueId)
        try promoteToOwner(owner)
    }

    func ownedVenues(now: Date) async throws -> [OwnedVenue] {
        let account = try requireRole([.owner, .admin])
        var result: [OwnedVenue] = []
        for item in try venues.venues(ownedBy: account.id) {
            let today = VenueClock.localTime(of: now, offsetMinutes: item.venue.utcOffsetMinutes).dateKey
            let list = try await reservations.reservations(atVenue: item.venue.id, now: now)
                .filter { $0.localRange.dateKey == today && $0.status != .cancelled }
                .sorted { $0.reservation.startsAt < $1.reservation.startsAt }
            result.append(OwnedVenue(item: item, today: list))
        }
        return result
    }

    // MARK: - Helpers

    /// Yetki kaydedilmiş hesaptan okunur; ekrandaki eski bir kopyaya güvenilmez.
    private func currentAccount() throws -> UserAccount {
        guard let accountId = session.accountId, let account = try accounts.account(id: accountId) else {
            throw AuthError.notSignedIn
        }
        return account
    }

    @discardableResult
    private func requireRole(_ allowed: Set<AccountRole>) throws -> UserAccount {
        let account = try currentAccount()
        guard allowed.contains(account.role) else { throw ManagementError.notAuthorized }
        return account
    }

    /// Boş e-posta sahip atanmadığı anlamına gelir.
    private func ownerAccount(for email: String) throws -> UserAccount? {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        guard let account = try accounts.account(email: trimmed) else { throw ManagementError.ownerNotFound }
        return account
    }

    /// Kullanıcı rolündeki hesap işletme sahibi olur; yönetici yöneticiliğini korur.
    private func promoteToOwner(_ account: UserAccount) throws {
        if account.role == .user {
            try accounts.setRole(.owner, of: account.id)
        }
    }
}
