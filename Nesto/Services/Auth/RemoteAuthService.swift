//
//  RemoteAuthService.swift
//  Nesto
//

import Combine
import Foundation

/// Hesapları ortak veritabanında tutan kimlik servisi; aynı hesapla her telefondan girilir.
///
/// Şifre yalnızca şifreli bağlantıyla kimlik servisine gider ve cihazda saklanmaz.
/// Rol sunucudan gelir; uygulama kendi hesabının rolünü değiştiremez.
final class RemoteAuthService: AuthServiceProtocol {

    // MARK: - Constants

    static let maxFailedAttempts = 5
    static let lockDuration: TimeInterval = 30

    // MARK: - Properties

    private let gateway: SupabaseGateway
    private let sessionStore: SessionStore
    private let reminderScheduler: ReminderSchedulerProtocol
    private let activeReservationIds: () -> Set<String>
    private let now: () -> Date

    private let accountSubject: CurrentValueSubject<UserAccount?, Never>
    private var failedAttempts: [String: (count: Int, lockedUntil: Date?)] = [:]

    var currentAccount: UserAccount? { accountSubject.value }

    var accountChanges: AnyPublisher<UserAccount?, Never> {
        accountSubject.eraseToAnyPublisher()
    }

    // MARK: - Init

    init(
        gateway: SupabaseGateway,
        sessionStore: SessionStore,
        reminderScheduler: ReminderSchedulerProtocol,
        activeReservationIds: @escaping () -> Set<String>,
        now: @escaping () -> Date = Date.init
    ) {
        self.gateway = gateway
        self.sessionStore = sessionStore
        self.reminderScheduler = reminderScheduler
        self.activeReservationIds = activeReservationIds
        self.now = now

        // Anahtar Zinciri uygulama silinince temizlenmez. Kimlik eşleşmiyorsa oturum eski bir
        // kurulumdan (ya da hesapların cihazda tutulduğu sürümden) kalmıştır ve kullanılmaz.
        if let stored = gateway.session, stored.profile.id == sessionStore.accountId {
            accountSubject = CurrentValueSubject(stored.profile.account)
        } else {
            accountSubject = CurrentValueSubject(nil)
            gateway.end()
            sessionStore.end()
        }
        gateway.onSessionLost = { [weak self] in
            self?.closeSession()
        }
    }

    // MARK: - Sign Up

    func signUp(_ form: SignUpForm) async throws -> UserAccount {
        guard form.isValid else { throw AuthError.invalidForm }
        let email = CredentialValidator.normalizedEmail(form.email)
        try await gateway.register(RemoteArguments.Registration(
            email: email,
            password: form.password,
            first_name: CredentialValidator.cleanedName(form.firstName),
            last_name: CredentialValidator.cleanedName(form.lastName),
            privacy_version: PrivacyNotice.version
        ))
        return begin(try await gateway.authenticate(email: email, password: form.password))
    }

    // MARK: - Sign In

    func signIn(email: String, password: String, portal: LoginPortal) async throws -> UserAccount {
        let email = CredentialValidator.normalizedEmail(email)
        try checkLock(for: email)

        let session: RemoteSession
        do {
            session = try await gateway.authenticate(email: email, password: password)
        } catch AuthError.invalidCredentials {
            registerFailure(for: email)
            throw AuthError.invalidCredentials
        }
        failedAttempts[email] = nil
        // Şifre doğrulandıktan sonra bakılır: şifreyi bilmeyen biri hesabın türünü öğrenemez.
        let expected = LoginPortal(role: session.profile.account.role)
        guard portal == expected else {
            gateway.revoke(session)
            throw AuthError.wrongPortal(expected)
        }
        return begin(session)
    }

    /// Apple girişi, ücretli Apple Developer hesabıyla sunucuda ayrıca tanımlanmalıdır; o zamana kadar
    /// kullanıcı e-posta ile devam etmeye yönlendirilir.
    func signInWithApple(_ credential: AppleCredential) async throws -> UserAccount {
        throw AuthError.appleSignInFailed
    }

    // MARK: - Account

    func updateName(firstName: String, lastName: String) async throws {
        guard CredentialValidator.nameError(firstName, field: "Ad") == nil,
              CredentialValidator.nameError(lastName, field: "Soyad") == nil else {
            throw AuthError.invalidForm
        }
        let profile: RemoteProfile = try await gateway.call("update_my_name", RemoteArguments.Name(
            p_first_name: CredentialValidator.cleanedName(firstName),
            p_last_name: CredentialValidator.cleanedName(lastName)
        ))
        apply(profile)
    }

    func refreshAccount() {
        Task { await reloadAccount() }
    }

    func signOut() {
        if let session = gateway.session {
            gateway.revoke(session)
        }
        closeSession()
    }

    func deleteAccount() async throws {
        let _: Bool = try await gateway.call("delete_my_account")
        closeSession()
    }

    /// Uygulama öne gelince hesap sunucudan yeniden okunur: rol değişmiş ya da hesap silinmiş olabilir.
    func verifyAppleSession() async {
        await reloadAccount()
    }

    // MARK: - Session

    private func begin(_ session: RemoteSession) -> UserAccount {
        let account = session.profile.account
        gateway.begin(session)
        sessionStore.begin(accountId: account.id)
        accountSubject.send(account)
        return account
    }

    /// Kapanan hesabın hatırlatıcıları bir sonraki kullanıcıya görünmesin.
    private func closeSession() {
        guard gateway.session != nil || currentAccount != nil else { return }
        activeReservationIds().forEach(reminderScheduler.cancelReminders(for:))
        gateway.end()
        sessionStore.end()
        accountSubject.send(nil)
    }

    private func reloadAccount() async {
        guard gateway.session != nil,
              let profile: RemoteProfile = try? await gateway.call("my_profile") else { return }
        apply(profile)
    }

    private func apply(_ profile: RemoteProfile) {
        guard gateway.session?.profile.id == profile.id else { return }
        gateway.updateProfile(profile)
        if currentAccount != profile.account {
            accountSubject.send(profile.account)
        }
    }

    // MARK: - Throttling

    /// Sunucunun kendi sınırına ek olarak, art arda hatalı girişler kısa süre bekletilir.
    private func checkLock(for email: String) throws {
        guard let lockedUntil = failedAttempts[email]?.lockedUntil else { return }
        let remaining = lockedUntil.timeIntervalSince(now())
        if remaining > 0 {
            throw AuthError.tooManyAttempts(seconds: Int(remaining.rounded(.up)))
        }
        failedAttempts[email] = nil
    }

    private func registerFailure(for email: String) {
        let count = (failedAttempts[email]?.count ?? 0) + 1
        failedAttempts[email] = count >= Self.maxFailedAttempts
            ? (0, now().addingTimeInterval(Self.lockDuration))
            : (count, nil)
    }
}
