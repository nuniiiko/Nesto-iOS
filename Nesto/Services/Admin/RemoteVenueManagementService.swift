//
//  RemoteVenueManagementService.swift
//  Nesto
//

import Combine
import Foundation

/// Yönetici ve işletme sahibi işlemlerini ortak veritabanında yapar.
///
/// Yetkiyi ve rezervasyon kurallarını veritabanı fonksiyonları denetler; uygulama atlatılıp
/// istek doğrudan gönderilse bile sonuç değişmez.
final class RemoteVenueManagementService: VenueManagementServiceProtocol {

    // MARK: - Properties

    private let gateway: SupabaseGateway
    private let venues: RemoteVenueRepository

    var changes: AnyPublisher<Void, Never> { gateway.changes }

    // MARK: - Init

    init(gateway: SupabaseGateway, venues: RemoteVenueRepository) {
        self.gateway = gateway
        self.venues = venues
    }

    // MARK: - VenueManagementServiceProtocol

    func currentRole() -> AccountRole? {
        gateway.session?.profile.account.role
    }

    func managedVenues() async throws -> [ManagedVenue] {
        async let owners: [String: String] = gateway.call("venue_owners")
        async let items = venues.venues()
        let (emails, list) = try await (owners, items)
        return list.map { ManagedVenue(item: $0, ownerEmail: emails[$0.venue.id]) }
    }

    func addVenue(_ draft: VenueDraft) async throws -> VenueWithTables {
        try validate(draft)
        // Silinmiş mekânların kimliği ve giriş kodu da yeniden kullanılmaz.
        let existing = try await venues.venuesIncludingRemoved()
        let item = VenueFactory.make(
            from: draft,
            existingIds: Set(existing.map(\.venue.id)),
            existingCodes: Set(existing.map(\.venue.checkInCode))
        )
        try await write("add_venue", RemoteArguments.NewVenue(p_venue: RemoteVenue(item: item), p_owner_email: draft.ownerEmail))
        return item
    }

    func updateVenue(_ venueId: String, with draft: VenueDraft) async throws {
        guard let item = try await venues.venue(id: venueId) else { throw ManagementError.venueNotFound }
        try validate(draft)
        let edited = VenueFactory.apply(draft, to: item)
        try await write("update_venue", RemoteArguments.EditedVenue(
            p_id: venueId,
            p_name: edited.venue.name,
            p_type: edited.venue.type.rawValue,
            p_district: edited.venue.district,
            p_address: edited.venue.address,
            p_hours: VenueDetailsPayload(item: edited).hours
        ))
    }

    func deleteVenue(_ venueId: String) async throws {
        try await write("delete_venue", RemoteArguments.VenueId(p_id: venueId))
    }

    func assignOwner(email: String, to venueId: String) async throws {
        try await write("assign_venue_owner", RemoteArguments.Owner(p_id: venueId, p_email: email))
    }

    func ownedVenues(now: Date) async throws -> [OwnedVenue] {
        async let request: RemoteOwnerPanel = gateway.call("owner_panel")
        async let items = venues.venues()
        let (panel, list) = try await (request, items)
        return list.filter { panel.venueIds.contains($0.venue.id) }.map { item in
            let today = VenueClock.localTime(of: now, offsetMinutes: item.venue.utcOffsetMinutes).dateKey
            let reservations = RemoteReservationRepository
                .details(for: panel.reservations.filter { $0.venueId == item.venue.id }, in: [item])
                .filter { $0.localRange.dateKey == today && $0.status != .cancelled }
            return OwnedVenue(item: item, today: reservations)
        }
    }

    // MARK: - Helpers

    private func validate(_ draft: VenueDraft) throws {
        if let message = draft.validationError {
            throw ManagementError.invalidDraft(message)
        }
    }

    private func write(_ function: String, _ arguments: any Encodable & Sendable) async throws {
        let _: Bool = try await gateway.call(function, arguments)
        gateway.notifyChange()
    }
}
