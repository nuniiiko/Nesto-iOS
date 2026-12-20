//
//  VenueCatalogService.swift
//  Nesto
//

import Foundation

// MARK: - VenueCatalogServiceProtocol

/// Mekânları anlık dolulukla birleştirerek ekranlara hazır özet verir.
protocol VenueCatalogServiceProtocol: AnyObject {
    func summaries(now: Date) async throws -> [VenueSummary]
    /// Mekân bulunamazsa `nil`.
    func summary(venueId: String, now: Date) async throws -> VenueSummary?
    func venues() async throws -> [VenueWithTables]
}

// MARK: - VenueCatalogService

/// Mekân ve rezervasyon repository'lerini birleştirir. Böylece doluluk hesabı
/// her ekranda tekrar yazılmaz.
final class VenueCatalogService: VenueCatalogServiceProtocol {

    // MARK: - Properties

    private let venueRepository: VenueRepositoryProtocol
    private let reservationRepository: ReservationRepositoryProtocol

    // MARK: - Init

    init(venueRepository: VenueRepositoryProtocol, reservationRepository: ReservationRepositoryProtocol) {
        self.venueRepository = venueRepository
        self.reservationRepository = reservationRepository
    }

    // MARK: - VenueCatalogServiceProtocol

    func summaries(now: Date) async throws -> [VenueSummary] {
        var result: [VenueSummary] = []
        for item in try await venueRepository.venues() {
            result.append(try await makeSummary(item, now: now))
        }
        return result
    }

    func summary(venueId: String, now: Date) async throws -> VenueSummary? {
        guard let item = try await venueRepository.venue(id: venueId) else { return nil }
        return try await makeSummary(item, now: now)
    }

    func venues() async throws -> [VenueWithTables] {
        try await venueRepository.venues()
    }

    // MARK: - Helpers

    private func makeSummary(_ item: VenueWithTables, now: Date) async throws -> VenueSummary {
        let busy: [BusyInterval]
        if let reference = VenueSummary.referenceTime(for: item.venue, now: now) {
            busy = try await reservationRepository.busyIntervals(for: item, on: reference.dateKey, excluding: nil)
        } else {
            busy = []
        }
        return VenueSummary(item: item, now: now, busy: busy)
    }
}
