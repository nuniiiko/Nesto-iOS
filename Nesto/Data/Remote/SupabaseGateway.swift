//
//  SupabaseGateway.swift
//  Nesto
//

import Combine
import Foundation
import NestoNetwork

/// Ortak veritabanının uygulamadaki tek kapısı.
///
/// Oturum anahtarını isteklere ekler, süresi dolunca yeniler ve sunucunun hata adlarını uygulamanın
/// kendi hatalarına çevirir. Repository ve servisler ağ ayrıntısını bilmez.
final class SupabaseGateway {

    // MARK: - Properties

    private let client: ClientProtocol
    private let vault: SessionVaultProtocol
    private let now: () -> Date
    private var refreshTask: Task<RemoteSession, Error>?
    private let changeSubject = PassthroughSubject<Void, Never>()

    private(set) var session: RemoteSession?
    /// Veri her değiştiğinde artar; kısa ömürlü kopyalar buna bakarak eskidiğini anlar.
    private(set) var generation = 0
    /// Sunucu oturumu artık tanımıyorsa (hesap silindi, anahtar geçersiz) çağrılır.
    var onSessionLost: (() -> Void)?

    /// Mekân ya da rezervasyon bu telefonda veya başka bir telefonda değişti.
    var changes: AnyPublisher<Void, Never> {
        changeSubject.eraseToAnyPublisher()
    }

    // MARK: - Init

    init(client: ClientProtocol, vault: SessionVaultProtocol, now: @escaping () -> Date = Date.init) {
        self.client = client
        self.vault = vault
        self.now = now
        session = vault.load()
    }

    // MARK: - Session

    func begin(_ session: RemoteSession) {
        self.session = session
        vault.save(session)
        generation += 1
    }

    func end() {
        session = nil
        refreshTask = nil
        vault.clear()
        generation += 1
    }

    /// Oturum bu arada kapandıysa ya da başka hesaba geçtiyse geç gelen yanıt yazılmaz.
    func updateProfile(_ profile: RemoteProfile) {
        guard var current = session, current.profile.id == profile.id, current.profile != profile else { return }
        current.profile = profile
        session = current
        vault.save(current)
    }

    func notifyChange() {
        generation += 1
        changeSubject.send()
    }

    // MARK: - Authentication

    /// Şifreyi doğrular ve hesabı okur. Oturumu açmaz; buna çağıran karar verir.
    func authenticate(email: String, password: String) async throws -> RemoteSession {
        let tokens: RemoteTokens = try await send(SupabaseRequest(
            path: "auth/v1/token",
            query: ["grant_type": "password"],
            body: RemoteArguments.Password(email: email, password: password)
        ))
        let profile: RemoteProfile = try await send(SupabaseRequest(
            path: "rest/v1/rpc/my_profile",
            accessToken: tokens.accessToken,
            body: RemoteArguments.None()
        ))
        return makeSession(tokens, profile: profile)
    }

    func register(_ registration: RemoteArguments.Registration) async throws {
        let _: RemoteArguments.Empty = try await send(SupabaseRequest(path: "functions/v1/register", body: registration))
    }

    /// Anahtarı sunucuda da geçersiz kılar. Bağlantı yoksa cihazdaki çıkış yine geçerlidir.
    func revoke(_ session: RemoteSession) {
        let client = client
        let request = SupabaseRequest(path: "auth/v1/logout", query: ["scope": "local"], accessToken: session.accessToken)
        Task {
            // Başarılı yanıtın gövdesi boştur; bu yüzden sonuç okunmaz.
            let _: RemoteArguments.Empty? = try? await client.send(request: request)
        }
    }

    // MARK: - Data

    /// Veritabanındaki bir fonksiyonu çağırır (POST).
    func call<Value: Decodable & Sendable>(
        _ function: String,
        _ arguments: any Encodable & Sendable = RemoteArguments.None()
    ) async throws -> Value {
        try await authorized(SupabaseRequest(path: "rest/v1/rpc/\(function)", body: arguments))
    }

    /// Tablodan okur (GET).
    func select<Value: Decodable & Sendable>(_ table: String, query: [String: String]) async throws -> Value {
        try await authorized(SupabaseRequest(path: "rest/v1/\(table)", query: query, method: .GET))
    }

    // MARK: - Sending

    private func authorized<Value: Decodable & Sendable>(_ request: SupabaseRequest) async throws -> Value {
        var request = request
        let current = try await validSession()
        request.accessToken = current.accessToken
        do {
            return try await sendRaw(request)
        } catch let error as NetworkError where Self.isUnauthorized(error) {
            // Anahtar beklenenden önce geçersizleştiyse bir kez yenilenip denenir.
            request.accessToken = try await refresh(current).accessToken
            return try await send(request)
        } catch {
            throw translated(error)
        }
    }

    private func send<Value: Decodable & Sendable>(_ request: SupabaseRequest) async throws -> Value {
        do {
            return try await sendRaw(request)
        } catch {
            throw translated(error)
        }
    }

    private func sendRaw<Value: Decodable & Sendable>(_ request: SupabaseRequest) async throws -> Value {
        try await client.send(request: request)
    }

    // MARK: - Token

    private func validSession() async throws -> RemoteSession {
        guard let session else { throw AuthError.notSignedIn }
        // Yolda süresi dolmasın diye bir dakika pay bırakılır.
        guard session.expiresAt.timeIntervalSince(now()) < 60 else { return session }
        return try await refresh(session)
    }

    /// Aynı anda gelen istekler tek yenilemeyi paylaşır; yenileme anahtarı bir kez kullanılabilir.
    private func refresh(_ stale: RemoteSession) async throws -> RemoteSession {
        if let session, session.accessToken != stale.accessToken { return session }
        if let refreshTask { return try await refreshTask.value }

        let task = Task { () throws -> RemoteSession in
            defer { refreshTask = nil }
            do {
                let tokens: RemoteTokens = try await sendRaw(SupabaseRequest(
                    path: "auth/v1/token",
                    query: ["grant_type": "refresh_token"],
                    body: RemoteArguments.Refresh(refresh_token: stale.refreshToken)
                ))
                guard let current = session, current.refreshToken == stale.refreshToken else { throw AuthError.notSignedIn }
                let renewed = makeSession(tokens, profile: current.profile)
                session = renewed
                vault.save(renewed)
                return renewed
            } catch NetworkError.rejected(let rejection) where (400...403).contains(rejection.statusCode) {
                if session?.refreshToken == stale.refreshToken {
                    onSessionLost?()
                }
                throw AuthError.notSignedIn
            }
        }
        refreshTask = task
        return try await task.value
    }

    private func makeSession(_ tokens: RemoteTokens, profile: RemoteProfile) -> RemoteSession {
        RemoteSession(
            accessToken: tokens.accessToken,
            refreshToken: tokens.refreshToken,
            expiresAt: now().addingTimeInterval(tokens.expiresIn),
            profile: profile
        )
    }

    // MARK: - Errors

    private static func isUnauthorized(_ error: NetworkError) -> Bool {
        switch error {
        case .statusCode(let code): return code == 401
        case .rejected(let rejection): return rejection.statusCode == 401
        default: return false
        }
    }

    private func translated(_ error: Error) -> Error {
        guard case NetworkError.rejected(let rejection) = error else { return error }
        let mapped = Self.appError(for: rejection)
        // Hesap başka bir cihazdan silinmiş: bu telefondaki oturum da kapanır.
        if mapped as? AuthError == .notSignedIn {
            onSessionLost?()
        }
        return mapped ?? error
    }

    /// Sunucudaki kural adlarının uygulamadaki karşılığı.
    static func appError(for rejection: ServerRejection) -> Error? {
        let count = Int(rejection.detail ?? "") ?? 1
        switch rejection.reason {
        case "not_signed_in": return AuthError.notSignedIn
        case "invalid_form", "validation_failed": return AuthError.invalidForm
        case "email_in_use": return AuthError.emailInUse
        case "invalid_credentials": return AuthError.invalidCredentials
        case "over_request_rate_limit": return AuthError.tooManyAttempts(seconds: 60)
        case "storage_failed": return AuthError.storageFailed
        case "table_unavailable": return RepositoryError.tableUnavailable
        case "outside_hours": return RepositoryError.outsideHours
        case "overlaps_own": return RepositoryError.overlapsOwnReservation
        case "not_modifiable": return RepositoryError.notModifiable
        case "still_active": return RepositoryError.stillActive
        case "session_not_active": return RepositoryError.sessionNotActive
        case "not_found": return RepositoryError.notFound
        case "not_authorized": return ManagementError.notAuthorized
        case "owner_not_found": return ManagementError.ownerNotFound
        case "venue_not_found": return ManagementError.venueNotFound
        case "venue_in_use": return ManagementError.venueInUse(count: count)
        case "hours_exclude_reservations": return ManagementError.hoursExcludeReservations(count: count)
        case "owner_has_reservations": return ManagementError.ownerHasReservations
        default: return nil
        }
    }
}
