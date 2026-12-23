//
//  AuthServiceTests.swift
//  NestoTests
//

import Foundation
import SwiftData
import Testing
@testable import Nesto

/// Kayıt, giriş, Apple ile giriş, kilitlenme ve hesap silme, bellek içi depoyla uçtan uca.
@Suite("Kimlik servisi")
struct AuthServiceTests {

    // MARK: - Fixture

    private let container = PersistenceController.makeContainer(inMemory: true)
    private let session = TestAuth.session()
    private let credentials = InMemoryCredentialStore()
    private let appleState = FakeAppleIDState()
    private let reminders = SpyReminderScheduler()
    private let clock = TestNow()

    private var context: ModelContext { container.mainContext }

    private func makeService() -> AuthService {
        let clock = clock
        return AuthService(
            accounts: SwiftDataAccountRepository(context: context),
            credentials: credentials,
            session: session,
            hasher: PasswordHasher(iterations: 1_000),
            appleState: appleState,
            reminderScheduler: reminders,
            now: { clock.date }
        )
    }

    // MARK: - Sign Up & Sign In

    @Test("Kayıt olan kullanıcı oturum açmış olur ve şifresiyle tekrar girebilir")
    func signUpThenSignIn() async throws {
        let service = makeService()
        let account = try await service.signUp(TestAuth.validForm(email: "  Ayse@Ornek.com "))
        #expect(account.email == "ayse@ornek.com")
        #expect(account.fullName == "Ayşe Yılmaz")
        #expect(account.privacyNoticeVersion == PrivacyNotice.version)
        #expect(session.accountId == account.id)
        #expect(credentials.hashes[account.id] != nil)

        service.signOut()
        #expect(service.currentAccount == nil)

        let signedIn = try await service.signIn(email: "AYSE@ornek.com", password: "Masa2026!", portal: .user)
        #expect(signedIn.id == account.id)
    }

    @Test("Aynı e-postayla ikinci hesap açılamaz")
    func duplicateEmail() async throws {
        let service = makeService()
        _ = try await service.signUp(TestAuth.validForm())
        service.signOut()
        await #expect(throws: AuthError.emailInUse) { try await service.signUp(TestAuth.validForm(email: "AYSE@ornek.com")) }
    }

    @Test("Geçersiz form kaydedilmez")
    func invalidForm() async {
        var form = TestAuth.validForm()
        form.acceptsPrivacyNotice = false
        await #expect(throws: AuthError.invalidForm) { try await makeService().signUp(form) }
    }

    @Test("Yanlış şifre ve kayıtlı olmayan e-posta aynı hatayı verir")
    func wrongCredentials() async throws {
        let service = makeService()
        _ = try await service.signUp(TestAuth.validForm())
        service.signOut()
        await #expect(throws: AuthError.invalidCredentials) { try await service.signIn(email: "ayse@ornek.com", password: "Yanlis2026!", portal: .user) }
        await #expect(throws: AuthError.invalidCredentials) { try await service.signIn(email: "yok@ornek.com", password: "Masa2026!", portal: .user) }
    }

    @Test("Beş hatalı denemeden sonra giriş 30 saniye kilitlenir")
    func lockout() async throws {
        let service = makeService()
        _ = try await service.signUp(TestAuth.validForm())
        service.signOut()

        for _ in 0..<AuthService.maxFailedAttempts {
            await #expect(throws: AuthError.invalidCredentials) { try await service.signIn(email: "ayse@ornek.com", password: "Yanlis2026!", portal: .user) }
        }
        // Kilitliyken doğru şifre de kabul edilmez.
        await #expect(throws: AuthError.tooManyAttempts(seconds: 30)) { try await service.signIn(email: "ayse@ornek.com", password: "Masa2026!", portal: .user) }

        clock.date = clock.date.addingTimeInterval(AuthService.lockDuration)
        _ = try await service.signIn(email: "ayse@ornek.com", password: "Masa2026!", portal: .user)
    }

    @Test("Uygulama yeniden açıldığında oturum hatırlanır")
    func restoresSession() async throws {
        let account = try await makeService().signUp(TestAuth.validForm())
        #expect(makeService().currentAccount?.id == account.id)
    }

    // MARK: - Apple

    @Test("Apple ile ilk giriş hesap açar, sonraki girişler aynı hesaba döner")
    func appleSignIn() async throws {
        let service = makeService()
        let first = try await service.signInWithApple(
            AppleCredential(userId: "apple-1", email: "gizli@privaterelay.appleid.com", givenName: "Mehmet", familyName: "Kaya")
        )
        #expect(first.provider == .apple)
        #expect(first.fullName == "Mehmet Kaya")

        service.signOut()
        // Apple ad ve e-postayı yalnızca ilk girişte verir.
        let second = try await service.signInWithApple(AppleCredential(userId: "apple-1", email: nil, givenName: nil, familyName: nil))
        #expect(second.id == first.id)
        #expect(second.fullName == "Mehmet Kaya")

        service.signOut()
        await #expect(throws: AuthError.usesAppleSignIn) {
            try await service.signIn(email: "gizli@privaterelay.appleid.com", password: "Masa2026!", portal: .user)
        }
    }

    @Test("Apple'ın doğruladığı e-posta mevcut hesaba bağlanır")
    func appleLinksExistingAccount() async throws {
        let service = makeService()
        let account = try await service.signUp(TestAuth.validForm())
        service.signOut()

        let viaApple = try await service.signInWithApple(AppleCredential(userId: "apple-2", email: "ayse@ornek.com", givenName: nil, familyName: nil))
        #expect(viaApple.id == account.id)
    }

    @Test("Apple izni geri alınınca oturum kapanır")
    func appleRevocation() async throws {
        let service = makeService()
        _ = try await service.signInWithApple(AppleCredential(userId: "apple-3", email: nil, givenName: "Can", familyName: "Demir"))
        appleState.revokedUserIds = ["apple-3"]
        await service.verifyAppleSession()
        #expect(service.currentAccount == nil)
        #expect(session.accountId == nil)
    }

    // MARK: - Account

    @Test("Ad ve soyad güncellenir")
    func updateName() async throws {
        let service = makeService()
        _ = try await service.signUp(TestAuth.validForm())
        try await service.updateName(firstName: "  Ayşe  Nur ", lastName: "Yılmaz")
        #expect(service.currentAccount?.fullName == "Ayşe Nur Yılmaz")
        await #expect(throws: AuthError.invalidForm) { try await service.updateName(firstName: "1", lastName: "Yılmaz") }
    }

    @Test("Cihazdaki ilk hesap örnek verileri devralır, sonraki hesap boş başlar")
    func firstAccountClaimsSampleData() async throws {
        SampleDataSeeder.seedIfNeeded(context: context, venues: SampleVenues.all, now: TestClock.date(10))
        let service = makeService()
        let repository = SwiftDataReservationRepository(context: context, session: session, venues: SampleVenues.all, simulator: OccupancySimulator())
        let profiles = SwiftDataProfileRepository(context: context, session: session)

        _ = try await service.signUp(TestAuth.validForm())
        #expect(try await repository.reservations(now: TestClock.date(10)).count == 4)
        #expect(try await profiles.profile().preferredFeatures == [.outlet, .quiet])

        service.signOut()
        _ = try await service.signUp(TestAuth.validForm(email: "ali@ornek.com"))
        #expect(try await repository.reservations(now: TestClock.date(10)).isEmpty)
        #expect(try await profiles.profile().preferredFeatures.isEmpty)
    }

    @Test("Hesap silinince verileri, şifre özeti ve hatırlatıcıları da silinir")
    func deleteAccount() async throws {
        SampleDataSeeder.seedIfNeeded(context: context, venues: SampleVenues.all, now: TestClock.date(10))
        let service = makeService()
        let account = try await service.signUp(TestAuth.validForm())

        try await service.deleteAccount()

        #expect(service.currentAccount == nil)
        #expect(credentials.hashes[account.id] == nil)
        #expect(reminders.cancelledIds == ["sample-1"])
        #expect(try context.fetchCount(FetchDescriptor<AccountRecord>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<ReservationRecord>()) == 0)
        #expect(try context.fetchCount(FetchDescriptor<ProfileRecord>()) == 0)
        await #expect(throws: AuthError.invalidCredentials) { try await service.signIn(email: "ayse@ornek.com", password: "Masa2026!", portal: .user) }
    }
}
