//
//  RemoteDataTests.swift
//  NestoTests
//

import Foundation
import NestoNetwork
import Testing
@testable import Nesto

// MARK: - Fakes

/// Ağa çıkmadan, isteğin yoluna göre sıradaki hazır yanıtı döndürür.
private final class FakeServer: ClientProtocol, @unchecked Sendable {

    private let lock = NSLock()
    private var replies: [String: [Result<String, NetworkError>]] = [:]
    private var log: [SupabaseRequest] = []

    var requests: [SupabaseRequest] { lock.withLock { log } }

    func count(_ path: String) -> Int { requests.filter { Self.key($0) == path }.count }

    /// Son yanıt kalıcıdır; öncekiler sırayla tüketilir.
    func reply(_ path: String, _ results: Result<String, NetworkError>...) {
        lock.withLock { replies[path] = results }
    }

    func send<T: Decodable & Sendable>(request: any Request) async throws -> T {
        guard let request = request as? SupabaseRequest else { throw NetworkError.badURL }
        await Task.yield()
        let result: Result<String, NetworkError>? = lock.withLock {
            log.append(request)
            let key = Self.key(request)
            guard var queue = replies[key], let first = queue.first else { return nil }
            if queue.count > 1 { queue.removeFirst(); replies[key] = queue }
            return first
        }
        guard let result else { throw NetworkError.statusCode(404) }
        return try JSONDecoder().decode(T.self, from: Data(try result.get().utf8))
    }

    private static func key(_ request: SupabaseRequest) -> String {
        let name = request.path.split(separator: "/").last.map(String.init) ?? ""
        return request.query?["grant_type"] ?? name
    }
}

private final class MemoryVault: SessionVaultProtocol {
    var session: RemoteSession?
    init(_ session: RemoteSession? = nil) { self.session = session }
    func load() -> RemoteSession? { session }
    func save(_ session: RemoteSession) { self.session = session }
    func clear() { session = nil }
}

private final class SilentScheduler: ReminderSchedulerProtocol {
    var cancelled: [String] = []
    func authorization() async -> ReminderAuthorization { .denied }
    func requestAuthorizationIfNeeded() async -> Bool { false }
    func scheduleReminders(for details: ReservationDetails, now: Date) async -> Bool { false }
    func cancelReminders(for reservationId: String) { cancelled.append(reservationId) }
}

private func rejected(_ reason: String, status: Int = 400, detail: String? = nil) -> Result<String, NetworkError> {
    .failure(.rejected(ServerRejection(statusCode: status, reason: reason, detail: detail)))
}

private func profileJSON(id: String = "u1", role: String = "user") -> String {
    #"{"id":"\#(id)","firstName":"Ada","lastName":"Deniz","email":"ada@example.com","provider":"password","role":"\#(role)","createdAt":1798000000.5,"privacyVersion":"1","privacyAcceptedAt":1798000000,"preferredFeatures":["quiet"]}"#
}

private func tokensJSON(_ name: String) -> String {
    #"{"access_token":"\#(name)","refresh_token":"r-\#(name)","expires_in":3600}"#
}

private func reservationJSON(status: String = "confirmed", start: Date = TestClock.date(14), hours: Double = 2) -> String {
    let from = start.timeIntervalSince1970
    return #"{"id":"res-1","number":12,"venueId":"satir-arasi","tableId":"satir-arasi-4","startsAt":\#(from),"endsAt":\#(from + hours * 3600),"status":"\#(status)","createdAt":\#(from),"checkedInAt":null,"endedAt":null,"earlyLeaveFee":null}"#
}

private func session(role: String = "user", expiresIn: TimeInterval = 3600) throws -> RemoteSession {
    RemoteSession(
        accessToken: "old", refreshToken: "r-old", expiresAt: Date().addingTimeInterval(expiresIn),
        profile: try JSONDecoder().decode(RemoteProfile.self, from: Data(profileJSON(role: role).utf8))
    )
}

private func venuesJSON(removed: Set<String> = []) throws -> String {
    let rows = SampleVenues.all.map { item in
        var row = RemoteVenue(item: item)
        row.isRemoved = removed.contains(item.venue.id)
        return row
    }
    return String(decoding: try JSONEncoder().encode(rows), as: UTF8.self)
}

// MARK: - Repositories

@Suite("Ortak veritabanı: mekân ve rezervasyon")
struct RemoteRepositoryTests {

    private let server = FakeServer()

    private func makeRepositories(removed: Set<String> = []) throws -> (SupabaseGateway, RemoteVenueRepository, RemoteReservationRepository) {
        server.reply("venues", .success(try venuesJSON(removed: removed)))
        let gateway = SupabaseGateway(client: server, vault: MemoryVault(try session()))
        let venues = RemoteVenueRepository(gateway: gateway)
        return (gateway, venues, RemoteReservationRepository(gateway: gateway, venues: venues))
    }

    @Test("Mekân sunucuya gidip gelince değişmez")
    func venueRoundTrip() async throws {
        let (_, venues, _) = try makeRepositories()
        #expect(try await venues.venues() == SampleVenues.all)
    }

    @Test("Silinen mekân listede yok, geçmiş rezervasyonda adı var")
    func removedVenueKeepsHistory() async throws {
        let (_, venues, reservations) = try makeRepositories(removed: ["satir-arasi"])
        server.reply("my_reservations", .success("[\(reservationJSON(status: "completed"))]"))
        #expect(try await venues.venue(id: "satir-arasi") == nil)
        #expect(try await reservations.reservations(now: Date()).first?.venueName == "Satır Arası")
    }

    @Test("Altı mekânın doluluğu tek istekle gelir; yazmadan sonra yeniden okunur")
    func sharesBusyRequest() async throws {
        let (_, _, reservations) = try makeRepositories()
        server.reply("busy_tables", .success("[\(reservationJSON())]"))
        for item in SampleVenues.all {
            let busy = try await reservations.busyIntervals(for: item, on: TestClock.tuesday, excluding: nil)
            #expect(busy.count == (item.venue.id == "satir-arasi" ? 1 : 0))
        }
        #expect(server.count("busy_tables") == 1)

        let item = try #require(SampleVenues.all.first { $0.venue.id == "satir-arasi" })
        let busy = try await reservations.busyIntervals(for: item, on: TestClock.tuesday, excluding: nil)
        #expect(busy == [BusyInterval(tableId: "satir-arasi-4", range: MinuteRange(start: 840, end: 960))])
        #expect(try await reservations.busyIntervals(for: item, on: TestClock.tuesday, excluding: "res-1").isEmpty)

        server.reply("cancel_reservation", .success(reservationJSON(status: "cancelled")))
        try await reservations.cancel("res-1", now: Date())
        _ = try await reservations.busyIntervals(for: item, on: TestClock.tuesday, excluding: nil)
        #expect(server.count("busy_tables") == 2)
    }

    @Test("Rezervasyon sunucunun numarasıyla döner; dolu masa ekrana doğru hatayla gelir")
    func createsReservation() async throws {
        let (_, _, reservations) = try makeRepositories()
        let request = NewReservation(
            venueId: "satir-arasi", tableId: "satir-arasi-4", startsAt: TestClock.date(14), endsAt: TestClock.date(16)
        )
        server.reply("create_reservation", .success(reservationJSON()), rejected("table_unavailable"))
        let details = try await reservations.create(request, now: Date())
        #expect(details.reservation.remoteId == 12)
        #expect(details.tableNumber == 4)
        #expect(details.reservation.startsAt == request.startsAt)
        await #expect(throws: RepositoryError.tableUnavailable) {
            try await reservations.create(request, now: Date())
        }
    }

    @Test("Bağlantı yoksa boş liste değil hata gösterilir")
    func offlineIsAnError() async throws {
        let (_, _, reservations) = try makeRepositories()
        server.reply("my_reservations", .failure(.requestFailed))
        await #expect(throws: NetworkError.requestFailed) { try await reservations.reservations(now: Date()) }
    }
}

// MARK: - Session

@Suite("Ortak veritabanı: oturum")
struct RemoteSessionTests {

    private let server = FakeServer()
    private let scheduler = SilentScheduler()
    private let defaults = UserDefaults(suiteName: "remote-\(UUID().uuidString)")!

    private func makeAuth(_ vault: MemoryVault, storedId: String? = "u1") -> (RemoteAuthService, SupabaseGateway) {
        let store = SessionStore(defaults: defaults)
        if let storedId { store.begin(accountId: storedId) }
        let gateway = SupabaseGateway(client: server, vault: vault)
        let auth = RemoteAuthService(
            gateway: gateway, sessionStore: store, reminderScheduler: scheduler, activeReservationIds: { ["res-1"] }
        )
        return (auth, gateway)
    }

    @Test("Kayıtlı oturum açılışta geri gelir; başka kurulumdan kalan oturum kullanılmaz")
    func restoresSession() throws {
        #expect(makeAuth(MemoryVault(try session())).0.currentAccount?.email == "ada@example.com")
        let stale = MemoryVault(try session())
        #expect(makeAuth(stale, storedId: "eski-yerel-hesap").0.currentAccount == nil)
        #expect(stale.session == nil)
    }

    @Test("Yanlış girişten oturum açılmaz, doğru giriş söylenir")
    func wrongPortal() async throws {
        let vault = MemoryVault()
        let (auth, _) = makeAuth(vault, storedId: nil)
        server.reply("password", .success(tokensJSON("a")))
        server.reply("my_profile", .success(profileJSON(role: "owner")))
        await #expect(throws: AuthError.wrongPortal(.owner)) {
            try await auth.signIn(email: "ada@example.com", password: "x", portal: .user)
        }
        #expect(auth.currentAccount == nil && vault.session == nil)
        #expect(try await auth.signIn(email: "ada@example.com", password: "x", portal: .owner).role == .owner)
        #expect(vault.session?.accessToken == "a")
    }

    @Test("Beş hatalı şifreden sonra kısa süre beklenir")
    func locksAfterFailures() async throws {
        let (auth, _) = makeAuth(MemoryVault(), storedId: nil)
        server.reply("password", rejected("invalid_credentials"))
        for _ in 0..<RemoteAuthService.maxFailedAttempts {
            await #expect(throws: AuthError.invalidCredentials) {
                try await auth.signIn(email: "ada@example.com", password: "x", portal: .user)
            }
        }
        await #expect(throws: AuthError.tooManyAttempts(seconds: 30)) {
            try await auth.signIn(email: "ada@example.com", password: "x", portal: .user)
        }
    }

    @Test("Süresi dolan anahtar, aynı anda gelen istekler için bir kez yenilenir")
    func refreshesOnce() async throws {
        let vault = MemoryVault(try session(expiresIn: -10))
        let (_, gateway) = makeAuth(vault)
        server.reply("refresh_token", .success(tokensJSON("new")))
        server.reply("change_version", .success("7"))
        async let first: Int = gateway.call("change_version")
        async let second: Int = gateway.call("change_version")
        #expect(try await [first, second] == [7, 7])
        #expect(server.count("refresh_token") == 1)
        #expect(vault.session?.refreshToken == "r-new")
        #expect(server.requests.last?.accessToken == "new")
    }

    @Test("Sunucu anahtarı erken reddederse yenilenip bir kez daha denenir")
    func retriesAfterUnauthorized() async throws {
        let (_, gateway) = makeAuth(MemoryVault(try session()))
        server.reply("change_version", rejected("JWT expired", status: 401), .success("3"))
        server.reply("refresh_token", .success(tokensJSON("new")))
        let version: Int = try await gateway.call("change_version")
        #expect(version == 3)
    }

    @Test("Yenileme reddedilirse oturum kapanır; yalnızca bağlantı yoksa açık kalır")
    func losesSession() async throws {
        let (auth, gateway) = makeAuth(MemoryVault(try session(expiresIn: -10)))
        server.reply("refresh_token", .failure(.requestFailed), rejected("refresh_token_not_found"))
        await #expect(throws: NetworkError.requestFailed) { let _: Int = try await gateway.call("change_version") }
        #expect(auth.currentAccount != nil)
        await #expect(throws: AuthError.notSignedIn) { let _: Int = try await gateway.call("change_version") }
        #expect(auth.currentAccount == nil)
        #expect(scheduler.cancelled == ["res-1"])
    }

    @Test("Başka telefondaki değişiklik bir kez bildirilir")
    func monitorsChanges() async throws {
        let (_, gateway) = makeAuth(MemoryVault(try session()))
        server.reply("change_version", .success("1"), .success("1"), .success("2"), .success("2"))
        var count = 0
        let monitor = RemoteChangeMonitor(gateway: gateway) { count += 1 }
        for _ in 0..<4 { await monitor.check() }
        #expect(count == 1)
    }

    @Test("Yönetim hataları sayılarıyla çevrilir")
    func mapsManagementErrors() {
        let error = SupabaseGateway.appError(for: ServerRejection(statusCode: 400, reason: "venue_in_use", detail: "2"))
        #expect(error as? ManagementError == .venueInUse(count: 2))
    }
}
