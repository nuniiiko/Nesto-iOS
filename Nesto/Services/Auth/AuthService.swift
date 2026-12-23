//
//  AuthService.swift
//  Nesto
//

import Combine
import Foundation

// MARK: - AuthServiceProtocol

/// Kayıt, giriş, çıkış ve hesap silme işlemlerinin sözleşmesi.
///
/// Ekranlar yalnızca bu protokolü bilir. Supabase gibi bir sunucuya geçildiğinde
/// yalnızca bu sözleşmeyi uygulayan sınıf değişir.
protocol AuthServiceProtocol: AnyObject {
    var currentAccount: UserAccount? { get }
    /// Oturum açıldığında, kapandığında ya da hesap güncellendiğinde yayın yapar.
    var accountChanges: AnyPublisher<UserAccount?, Never> { get }

    func signUp(_ form: SignUpForm) async throws -> UserAccount
    func signIn(email: String, password: String) async throws -> UserAccount
    /// Giriş ekranında seçilen girişe göre: hesabın rolü bu girişe ait değilse oturum açılmaz.
    func signIn(email: String, password: String, portal: AccountRole) async throws -> UserAccount
    func signInWithApple(_ credential: AppleCredential) async throws -> UserAccount
    func updateName(firstName: String, lastName: String) async throws
    func signOut()
    func deleteAccount() async throws
    /// Apple ile açılan oturumun, kullanıcı Ayarlar'dan izni geri aldıysa kapatılması.
    func verifyAppleSession() async
}

// MARK: - AuthService

/// Hesapları cihazda tutan kimlik servisi.
///
/// - Şifre hiçbir yerde düz metin olarak saklanmaz; yalnızca PBKDF2 özeti Anahtar Zinciri'ndedir.
/// - Art arda hatalı girişler kısa bir süre kilitlenir.
/// - Hata mesajı, e-postanın mı şifrenin mi yanlış olduğunu söylemez.
final class AuthService: AuthServiceProtocol {

    // MARK: - Constants

    static let maxFailedAttempts = 5
    static let lockDuration: TimeInterval = 30

    // MARK: - Properties

    private let accounts: AccountRepositoryProtocol
    private let credentials: CredentialStoreProtocol
    private let session: SessionStore
    private let hasher: PasswordHasher
    private let appleState: AppleIDStateChecking
    private let reminderScheduler: ReminderSchedulerProtocol
    private let now: () -> Date

    private let accountSubject: CurrentValueSubject<UserAccount?, Never>
    private var failedAttempts: [String: (count: Int, lockedUntil: Date?)] = [:]
    /// Kayıtlı olmayan e-postalarda da aynı süre harcansın diye kullanılan sahte özet.
    private var decoyHash: PasswordHash?

    var currentAccount: UserAccount? { accountSubject.value }

    var accountChanges: AnyPublisher<UserAccount?, Never> {
        accountSubject.eraseToAnyPublisher()
    }

    // MARK: - Init

    init(
        accounts: AccountRepositoryProtocol,
        credentials: CredentialStoreProtocol,
        session: SessionStore,
        hasher: PasswordHasher = PasswordHasher(),
        appleState: AppleIDStateChecking,
        reminderScheduler: ReminderSchedulerProtocol,
        now: @escaping () -> Date = Date.init
    ) {
        self.accounts = accounts
        self.credentials = credentials
        self.session = session
        self.hasher = hasher
        self.appleState = appleState
        self.reminderScheduler = reminderScheduler
        self.now = now

        // Kayıtlı oturum hâlâ geçerli bir hesaba işaret ediyorsa uygulama doğrudan açılır.
        let restored = session.accountId.flatMap { try? accounts.account(id: $0) }
        if restored == nil {
            session.end()
        }
        accountSubject = CurrentValueSubject(restored)
    }

    // MARK: - Admin

    /// Kodda tanımlı yönetici hesabını ve şifre özetini hazırlar. Oturum geri yüklenmeden önce,
    /// uygulama açılırken çağrılır: eski sürümde yönetici olmuş bir hesap yönetici sekmesini görmesin.
    static func prepareAdminAccount(
        accounts: AccountRepositoryProtocol,
        credentials: CredentialStoreProtocol,
        account: UserAccount = AdminAccount.account(createdAt: Date()),
        passwordHash: PasswordHash = AdminAccount.passwordHash
    ) throws {
        let admin = try accounts.ensureAdmin(account)
        if try credentials.load(for: admin.id) != passwordHash {
            try credentials.save(passwordHash, for: admin.id)
        }
    }

    // MARK: - Sign Up

    func signUp(_ form: SignUpForm) async throws -> UserAccount {
        guard form.isValid else { throw AuthError.invalidForm }
        let email = CredentialValidator.normalizedEmail(form.email)
        guard try accounts.account(email: email) == nil else { throw AuthError.emailInUse }

        let hash = try await makeHash(for: form.password)
        let account = UserAccount(
            id: UUID().uuidString,
            firstName: CredentialValidator.cleanedName(form.firstName),
            lastName: CredentialValidator.cleanedName(form.lastName),
            email: email,
            provider: .password,
            createdAt: now(),
            privacyNoticeVersion: PrivacyNotice.version,
            privacyNoticeAcceptedAt: now()
        )
        // Önce şifre özeti yazılır: hesap kaydı başarısız olursa geride yalnızca kullanılmayan bir özet kalır.
        try credentials.save(hash, for: account.id)
        do {
            try accounts.insert(account, appleUserId: nil)
        } catch {
            try? credentials.delete(for: account.id)
            throw AuthError.storageFailed
        }
        // Kayıttan sonra yeniden okunur: kaydedilen hali esas alınır.
        let stored = (try? accounts.account(id: account.id)) ?? account
        begin(stored)
        return stored
    }

    // MARK: - Sign In

    func signIn(email: String, password: String) async throws -> UserAccount {
        let account = try await authenticate(email: email, password: password)
        begin(account)
        return account
    }

    func signIn(email: String, password: String, portal: AccountRole) async throws -> UserAccount {
        let account = try await authenticate(email: email, password: password)
        // Rol, şifre doğrulandıktan sonra söylenir: yanlış şifreyle hesabın türü öğrenilemez.
        guard account.role == portal else { throw AuthError.wrongPortal(account.role) }
        begin(account)
        return account
    }

    /// E-posta ve şifreyi doğrular; oturumu açmaz.
    private func authenticate(email: String, password: String) async throws -> UserAccount {
        let email = CredentialValidator.normalizedEmail(email)
        try checkLock(for: email)

        let account = try accounts.account(email: email)
        let stored = try account.flatMap { try credentials.load(for: $0.id) }

        if let account, account.provider == .apple, stored == nil {
            throw AuthError.usesAppleSignIn
        }

        let isValid: Bool
        if let stored {
            isValid = await verify(password, against: stored)
        } else {
            _ = await verify(password, against: try await decoy())
            isValid = false
        }

        guard isValid, let account else {
            registerFailure(for: email)
            throw AuthError.invalidCredentials
        }
        failedAttempts[email] = nil
        return account
    }

    func signInWithApple(_ credential: AppleCredential) async throws -> UserAccount {
        if let existing = try accounts.account(appleUserId: credential.userId) {
            begin(existing)
            return existing
        }

        // Apple'ın doğruladığı e-posta mevcut bir hesaba aitse, hesap Apple kimliğine bağlanır.
        if let email = credential.email, let existing = try accounts.account(email: email) {
            try accounts.linkAppleUserId(credential.userId, to: existing.id)
            begin(existing)
            return existing
        }

        // Apple adı yalnızca ilk girişte verir; gelmezse kullanıcı profilden düzenleyebilir.
        let firstName = CredentialValidator.cleanedName(credential.givenName ?? "")
        let account = UserAccount(
            id: UUID().uuidString,
            firstName: firstName.isEmpty ? "Nesto" : firstName,
            lastName: firstName.isEmpty ? "kullanıcısı" : CredentialValidator.cleanedName(credential.familyName ?? ""),
            email: credential.email.map(CredentialValidator.normalizedEmail) ?? "",
            provider: .apple,
            createdAt: now(),
            privacyNoticeVersion: PrivacyNotice.version,
            privacyNoticeAcceptedAt: now()
        )
        do {
            try accounts.insert(account, appleUserId: credential.userId)
        } catch {
            throw AuthError.storageFailed
        }
        let stored = (try? accounts.account(id: account.id)) ?? account
        begin(stored)
        return stored
    }

    // MARK: - Account

    func updateName(firstName: String, lastName: String) async throws {
        guard let accountId = session.accountId else { throw AuthError.notSignedIn }
        guard CredentialValidator.nameError(firstName, field: "Ad") == nil,
              CredentialValidator.nameError(lastName, field: "Soyad") == nil else {
            throw AuthError.invalidForm
        }
        let updated = try accounts.updateName(
            firstName: CredentialValidator.cleanedName(firstName),
            lastName: CredentialValidator.cleanedName(lastName),
            of: accountId
        )
        accountSubject.send(updated)
    }

    func signOut() {
        cancelReminders()
        session.end()
        accountSubject.send(nil)
    }

    func deleteAccount() async throws {
        guard let accountId = session.accountId else { throw AuthError.notSignedIn }
        cancelReminders()
        do {
            try accounts.deleteAccount(accountId)
            try credentials.delete(for: accountId)
        } catch {
            throw AuthError.storageFailed
        }
        session.end()
        accountSubject.send(nil)
    }

    func verifyAppleSession() async {
        guard let account = currentAccount,
              let appleUserId = try? accounts.appleUserId(of: account.id) else { return }
        if await appleState.isRevoked(userId: appleUserId), currentAccount?.id == account.id {
            signOut()
        }
    }

    // MARK: - Session

    private func begin(_ account: UserAccount) {
        session.begin(accountId: account.id)
        accountSubject.send(account)
    }

    /// Çıkışta hatırlatıcılar kaldırılır: kapanan hesabın bildirimi bir sonraki kullanıcıya görünmesin.
    private func cancelReminders() {
        guard let accountId = session.accountId,
              let ids = try? accounts.activeReservationIds(of: accountId) else { return }
        ids.forEach(reminderScheduler.cancelReminders(for:))
    }

    // MARK: - Throttling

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
        if count >= Self.maxFailedAttempts {
            failedAttempts[email] = (0, now().addingTimeInterval(Self.lockDuration))
        } else {
            failedAttempts[email] = (count, nil)
        }
    }

    // MARK: - Hashing

    /// PBKDF2 bilerek yavaştır; arayüz donmasın diye arka planda hesaplanır.
    private func makeHash(for password: String) async throws -> PasswordHash {
        let hasher = hasher
        return try await Task.detached(priority: .userInitiated) { try hasher.makeHash(for: password) }.value
    }

    private func verify(_ password: String, against stored: PasswordHash) async -> Bool {
        let hasher = hasher
        return await Task.detached(priority: .userInitiated) { hasher.verify(password, against: stored) }.value
    }

    private func decoy() async throws -> PasswordHash {
        if let decoyHash { return decoyHash }
        let created = try await makeHash(for: UUID().uuidString)
        decoyHash = created
        return created
    }
}
