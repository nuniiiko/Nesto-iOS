//
//  VenueRepository.swift
//  Nesto
//

import Foundation

// MARK: - VenueRepositoryProtocol

/// Mekân ve masaların kaynağı. Ekranlar yalnızca bu sözleşmeyi bilir.
protocol VenueRepositoryProtocol: AnyObject {
    func venues() async throws -> [VenueWithTables]
    /// Mekân bulunamazsa `nil`.
    func venue(id: String) async throws -> VenueWithTables?
}

// MARK: - SampleVenueRepository

/// Uygulamayla gelen örnek mekânları döndürür.
///
/// Küçük bir gecikme eklenir; böylece yükleme durumları gerçek bir ağdaki gibi görülebilir.
final class SampleVenueRepository: VenueRepositoryProtocol {

    // MARK: - Properties

    private let catalog: [VenueWithTables]
    private let latency: Duration

    // MARK: - Init

    init(venues: [VenueWithTables], latency: Duration = .milliseconds(350)) {
        self.catalog = venues
        self.latency = latency
    }

    // MARK: - VenueRepositoryProtocol

    func venues() async throws -> [VenueWithTables] {
        try await Task.sleep(for: latency)
        return catalog
    }

    func venue(id: String) async throws -> VenueWithTables? {
        try await venues().first { $0.venue.id == id }
    }
}
