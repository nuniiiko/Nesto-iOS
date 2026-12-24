//
//  RemoteVenueRepository.swift
//  Nesto
//

import Foundation

/// Mekânları ortak veritabanından okur; yöneticinin eklediği firma bütün telefonlarda görünür.
final class RemoteVenueRepository: VenueRepositoryProtocol {

    // MARK: - Properties

    private let gateway: SupabaseGateway
    private let shared = SharedFetch<[RemoteVenue]>()

    // MARK: - Init

    init(gateway: SupabaseGateway) {
        self.gateway = gateway
    }

    // MARK: - VenueRepositoryProtocol

    func venues() async throws -> [VenueWithTables] {
        try await rows().filter { $0.isRemoved != true }.compactMap(\.item)
    }

    func venue(id: String) async throws -> VenueWithTables? {
        try await venues().first { $0.venue.id == id }
    }

    // MARK: - Removed Venues

    /// Silinmişler dahil bütün mekânlar: geçmiş rezervasyonların adı ve kimlik çakışması için.
    func venuesIncludingRemoved() async throws -> [VenueWithTables] {
        try await rows().compactMap(\.item)
    }

    // MARK: - Helpers

    private func rows() async throws -> [RemoteVenue] {
        let gateway = gateway
        return try await shared.value(generation: gateway.generation) {
            try await gateway.select("venues", query: ["select": RemoteVenue.columns, "order": "sort_order"])
        }
    }
}
