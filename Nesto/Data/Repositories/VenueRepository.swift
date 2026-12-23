//
//  VenueRepository.swift
//  Nesto
//

import Combine
import Foundation
import SwiftData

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

// MARK: - VenueStoreProtocol

/// Mekânların yazılabilir kaynağı: yönetici mekân ekler ve sahip atar; yönetici ve sahip düzenler ve siler.
///
/// Okuma tarafı `VenueRepositoryProtocol` ile aynıdır; ekranlar mekânın koddan mı
/// veritabanından mı geldiğini bilmez.
protocol VenueStoreProtocol: VenueRepositoryProtocol {
    var changes: AnyPublisher<Void, Never> { get }
    /// Eşzamanlı okuma; rezervasyon kuralları her kontrolde güncel mekân listesini kullanır.
    func allVenues() throws -> [VenueWithTables]
    func insert(_ item: VenueWithTables, ownerAccountId: String?) throws
    func setOwner(_ accountId: String?, of venueId: String) throws
    func ownerId(of venueId: String) throws -> String?
    func venues(ownedBy accountId: String) throws -> [VenueWithTables]
    /// Silinenler dahil kullanılmış kimlik ve giriş kodları; yeni mekân bunlarla çakışmaz.
    func usedIdentifiers() throws -> (ids: Set<String>, codes: Set<String>)
    func update(_ item: VenueWithTables) throws
    /// Mekânı listelerden kaldırır ve geçmiş rezervasyon kayıtlarını siler.
    func remove(_ venueId: String) throws
}

// MARK: - SwiftDataVenueRepository

/// Mekânları SwiftData'da saklar. İlk açılışta örnek mekânlar veritabanına yazılır.
final class SwiftDataVenueRepository: VenueStoreProtocol {

    // MARK: - Properties

    private let context: ModelContext
    private let now: () -> Date
    private let changeSubject = PassthroughSubject<Void, Never>()
    /// Mekânlar sık okunur, nadiren değişir; her yazmada temizlenir.
    private var cache: [VenueWithTables]?

    var changes: AnyPublisher<Void, Never> {
        changeSubject.eraseToAnyPublisher()
    }

    // MARK: - Init

    init(context: ModelContext, now: @escaping () -> Date = Date.init) {
        self.context = context
        self.now = now
    }

    // MARK: - Seeding

    /// Veritabanında olmayan örnek mekânları ekler; var olanlara (ve sahiplerine) dokunmaz.
    /// Silinen örnek mekânın kaydı durduğu için o mekân yeniden eklenmez.
    func seedIfNeeded(_ venues: [VenueWithTables]) {
        guard let existing = try? Set(context.fetch(FetchDescriptor<VenueRecord>()).map(\.id)) else { return }
        let missing = venues.enumerated().filter { !existing.contains($0.element.venue.id) }
        guard !missing.isEmpty else { return }
        for (index, item) in missing {
            context.insert(VenueRecord(item: item, ownerAccountId: nil, sortOrder: index, createdAt: now()))
        }
        try? context.save()
        cache = nil
    }

    // MARK: - VenueRepositoryProtocol

    func venues() async throws -> [VenueWithTables] {
        try allVenues()
    }

    func venue(id: String) async throws -> VenueWithTables? {
        try record(id)?.item
    }

    // MARK: - VenueStoreProtocol

    func allVenues() throws -> [VenueWithTables] {
        if let cache { return cache }
        let loaded = try records().compactMap(\.item)
        cache = loaded
        return loaded
    }

    func insert(_ item: VenueWithTables, ownerAccountId: String?) throws {
        let nextOrder = (try context.fetch(FetchDescriptor<VenueRecord>()).map(\.sortOrder).max() ?? -1) + 1
        context.insert(VenueRecord(item: item, ownerAccountId: ownerAccountId, sortOrder: nextOrder, createdAt: now()))
        try saveAndNotify()
    }

    func setOwner(_ accountId: String?, of venueId: String) throws {
        guard let record = try record(venueId) else { throw ManagementError.venueNotFound }
        record.ownerAccountId = accountId
        try saveAndNotify()
    }

    func ownerId(of venueId: String) throws -> String? {
        try record(venueId)?.ownerAccountId
    }

    func venues(ownedBy accountId: String) throws -> [VenueWithTables] {
        try context.fetch(FetchDescriptor<VenueRecord>(
            predicate: #Predicate { $0.ownerAccountId == accountId && !$0.isRemoved },
            sortBy: [SortDescriptor(\.sortOrder)]
        )).compactMap(\.item)
    }

    func usedIdentifiers() throws -> (ids: Set<String>, codes: Set<String>) {
        let all = try context.fetch(FetchDescriptor<VenueRecord>())
        return (Set(all.map(\.id)), Set(all.map(\.checkInCode)))
    }

    func update(_ item: VenueWithTables) throws {
        guard let record = try record(item.venue.id) else { throw ManagementError.venueNotFound }
        record.update(with: item)
        try saveAndNotify()
    }

    func remove(_ venueId: String) throws {
        guard let record = try record(venueId) else { throw ManagementError.venueNotFound }
        record.isRemoved = true
        record.ownerAccountId = nil
        let reservations = try context.fetch(FetchDescriptor<ReservationRecord>(predicate: #Predicate { $0.venueId == venueId }))
        reservations.forEach(context.delete)
        try saveAndNotify()
    }

    // MARK: - Helpers

    /// Silinmemiş mekân kayıtları.
    private func records() throws -> [VenueRecord] {
        try context.fetch(FetchDescriptor<VenueRecord>(predicate: #Predicate { !$0.isRemoved }, sortBy: [SortDescriptor(\.sortOrder)]))
    }

    private func record(_ id: String) throws -> VenueRecord? {
        var descriptor = FetchDescriptor<VenueRecord>(predicate: #Predicate { $0.id == id && !$0.isRemoved })
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }

    private func saveAndNotify() throws {
        try context.save()
        cache = nil
        changeSubject.send()
    }
}
