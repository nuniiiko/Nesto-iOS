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
    /// Yaklaşan ya da süren rezervasyonu olan firma silinemez; kullanıcının masası ortada kalırdı.
    case venueInUse(count: Int)
    /// Yeni saatler, daha önce alınmış bir rezervasyonu dışarıda bırakıyor.
    case hoursExcludeReservations(count: Int)
    /// Sahip olunca masa ekranları kapanır; hesap önce kendi rezervasyonlarını bitirmeli.
    case ownerHasReservations
}

extension ManagementError: LocalizedError {

    var errorDescription: String? {
        switch self {
        case .notAuthorized: return "Bu işlem için yetkin yok."
        case .invalidDraft(let message): return message
        case .ownerNotFound: return "Bu e-postayla kayıtlı bir hesap yok. Sahip önce uygulamada hesap açmalı."
        case .venueNotFound: return "Mekân bulunamadı."
        case .venueInUse(let count):
            return "Bu firmada yaklaşan ya da süren \(count) rezervasyon var. Bunlar bitmeden firma silinemez."
        case .hoursExcludeReservations(let count):
            return "Yeni saatlerin dışında kalan \(count) rezervasyon var. Saatleri bunları kapsayacak şekilde seç."
        case .ownerHasReservations:
            return "Bu hesabın yaklaşan ya da süren bir masa rezervasyonu var. Rezervasyon bitince ya da iptal edilince sahip yapılabilir."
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
    /// Yönetici her firmayı, işletme sahibi yalnızca kendi firmasını düzenler.
    func updateVenue(_ venueId: String, with draft: VenueDraft) async throws
    /// Yönetici her firmayı, işletme sahibi yalnızca kendi firmasını siler.
    func deleteVenue(_ venueId: String) async throws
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
    private let now: () -> Date

    var changes: AnyPublisher<Void, Never> {
        venues.changes.merge(with: reservations.changes).eraseToAnyPublisher()
    }

    // MARK: - Init

    init(
        accounts: AccountRepositoryProtocol,
        venues: VenueStoreProtocol,
        reservations: ReservationRepositoryProtocol,
        session: SessionStore,
        now: @escaping () -> Date = Date.init
    ) {
        self.accounts = accounts
        self.venues = venues
        self.reservations = reservations
        self.session = session
        self.now = now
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
        try owner.map(requireAssignable)
        // Silinmiş mekânların kimliği ve giriş kodu da kullanılmış sayılır.
        let existing = try venues.allVenues() + venues.removedVenues()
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

    func updateVenue(_ venueId: String, with draft: VenueDraft) async throws {
        let item = try requireManageable(venueId)
        if let message = draft.validationError {
            throw ManagementError.invalidDraft(message)
        }
        let edited = VenueFactory.apply(draft, to: item)
        if edited.venue.hours != item.venue.hours {
            let excluded = try await activeReservations(at: venueId).filter { details in
                let local = details.localRange
                guard let open = Availability.hours(edited.venue.hours, on: local.dateKey) else { return true }
                return local.range.start < open.start || local.range.end > open.end
            }
            guard excluded.isEmpty else { throw ManagementError.hoursExcludeReservations(count: excluded.count) }
        }
        try venues.update(edited)
    }

    func deleteVenue(_ venueId: String) async throws {
        _ = try requireManageable(venueId)
        let active = try await activeReservations(at: venueId)
        guard active.isEmpty else { throw ManagementError.venueInUse(count: active.count) }
        let ownerId = try venues.ownerId(of: venueId)
        try venues.remove(venueId)
        try demoteIfNoVenueLeft(ownerId)
    }

    func assignOwner(email: String, to venueId: String) async throws {
        _ = try requireRole([.admin])
        guard let owner = try ownerAccount(for: email) else { throw ManagementError.ownerNotFound }
        try requireAssignable(owner)
        let previousOwnerId = try venues.ownerId(of: venueId)
        try venues.setOwner(owner.id, of: venueId)
        try promoteToOwner(owner)
        try demoteIfNoVenueLeft(previousOwnerId)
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

    /// Mekânı bulur ve hesabın onu yönetebildiğini doğrular: yönetici hepsini, sahip yalnızca kendisininkini.
    private func requireManageable(_ venueId: String) throws -> VenueWithTables {
        let account = try requireRole([.admin, .owner])
        guard let item = try venues.allVenues().first(where: { $0.venue.id == venueId }) else {
            throw ManagementError.venueNotFound
        }
        guard try account.role == .admin || venues.ownerId(of: venueId) == account.id else {
            throw ManagementError.notAuthorized
        }
        return item
    }

    private func activeReservations(at venueId: String) async throws -> [ReservationDetails] {
        try await reservations.reservations(atVenue: venueId, now: now()).filter(\.status.blocksTable)
    }

    /// Kullanıcı hesabı sahip olunca kendi rezervasyonlarını göremez; açık rezervasyonu varken atanmaz.
    private func requireAssignable(_ account: UserAccount) throws {
        if account.role == .user, try accounts.hasActiveReservations(account.id, now: now()) {
            throw ManagementError.ownerHasReservations
        }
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

    /// Son mekânı da elinden çıkan işletme sahibi yeniden kullanıcı olur; masa ayırtabilir.
    private func demoteIfNoVenueLeft(_ accountId: String?) throws {
        guard let accountId, let account = try accounts.account(id: accountId), account.role == .owner,
              try venues.venues(ownedBy: accountId).isEmpty else { return }
        try accounts.setRole(.user, of: accountId)
    }
}
