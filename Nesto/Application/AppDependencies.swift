//
//  AppDependencies.swift
//  Nesto
//

import Foundation
import NestoNetwork
import SwiftData

/// Uygulamanın bütün bağımlılıklarını bir arada tutan kap (composition root).
///
/// Ekranlar bu nesneyi router üzerinden alır. Supabase'e geçerken yalnızca
/// `live()` içindeki repository sınıfları değişir; ekranlara dokunulmaz.
final class AppDependencies {

    // MARK: - Properties

    let modelContainer: ModelContainer
    let client: ClientProtocol
    let authService: AuthServiceProtocol
    let venueRepository: VenueRepositoryProtocol
    let reservationRepository: ReservationRepositoryProtocol
    let profileRepository: ProfileRepositoryProtocol
    let catalog: VenueCatalogServiceProtocol
    let weatherService: WeatherServiceProtocol
    let reminderScheduler: ReminderSchedulerProtocol
    /// Yönetici ve işletme sahibi işlemleri (rol denetimi burada).
    let management: VenueManagementServiceProtocol

    /// Arayüz, örnek veriyi gerçek gibi göstermemek için bu bayrağa bakar.
    let usesSampleData: Bool

    // MARK: - Init

    init(
        modelContainer: ModelContainer,
        client: ClientProtocol,
        authService: AuthServiceProtocol,
        venueRepository: VenueRepositoryProtocol,
        reservationRepository: ReservationRepositoryProtocol,
        profileRepository: ProfileRepositoryProtocol,
        weatherService: WeatherServiceProtocol,
        reminderScheduler: ReminderSchedulerProtocol,
        management: VenueManagementServiceProtocol,
        usesSampleData: Bool
    ) {
        self.modelContainer = modelContainer
        self.client = client
        self.authService = authService
        self.venueRepository = venueRepository
        self.reservationRepository = reservationRepository
        self.profileRepository = profileRepository
        self.catalog = VenueCatalogService(venueRepository: venueRepository, reservationRepository: reservationRepository)
        self.weatherService = weatherService
        self.reminderScheduler = reminderScheduler
        self.management = management
        self.usesSampleData = usesSampleData
    }

    // MARK: - Factory

    /// Gerçek uygulamanın bağımlılıkları. `inMemory` önizlemeler ve testler içindir.
    static func live(inMemory: Bool = false) -> AppDependencies {
        let container = PersistenceController.makeContainer(inMemory: inMemory)
        let context = container.mainContext
        let venues = SampleVenues.all
        SampleDataSeeder.seedIfNeeded(context: context, venues: venues, now: .now)

        // Mekânlar artık veritabanında: örnek mekânlar ilk açılışta yazılır, yönetici yenilerini ekler.
        let venueStore = SwiftDataVenueRepository(context: context)
        venueStore.seedIfNeeded(venues)

        // Tek yönetici kodda tanımlı hesaptır (AdminAccount); oturum geri yüklenmeden önce hazırlanır.
        let accounts = SwiftDataAccountRepository(context: context)
        let credentials = KeychainCredentialStore()
        try? AuthService.prepareAdminAccount(accounts: accounts, credentials: credentials)

        let client = Client()
        let session = SessionStore()
        let reminderScheduler = NotificationReminderScheduler()
        let authService = AuthService(
            accounts: accounts,
            credentials: credentials,
            session: session,
            appleState: AppleIDStateChecker(),
            reminderScheduler: reminderScheduler
        )
        let reservationRepository = SwiftDataReservationRepository(
            context: context,
            session: session,
            venueProvider: { (try? venueStore.allVenues()) ?? venues },
            simulator: OccupancySimulator(),
            // Ortak veritabanı yapılandırıldıysa rezervasyonlar telefonlar arasında paylaşılır.
            shared: SupabaseConfig.isConfigured ? SupabaseReservationStore(client: client) : nil
        )
        return AppDependencies(
            modelContainer: container,
            client: client,
            authService: authService,
            venueRepository: venueStore,
            reservationRepository: reservationRepository,
            profileRepository: SwiftDataProfileRepository(context: context, session: session),
            weatherService: WeatherService(client: client),
            reminderScheduler: reminderScheduler,
            management: VenueManagementService(
                accounts: accounts,
                venues: venueStore,
                reservations: reservationRepository,
                session: session
            ),
            usesSampleData: true
        )
    }
}
