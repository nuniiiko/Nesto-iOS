//
//  AppDependencies.swift
//  Nesto
//

import Foundation
import NestoNetwork
import SwiftData

/// Uygulamanın bütün bağımlılıklarını bir arada tutan kap (composition root).
///
/// Ekranlar bu nesneyi router üzerinden alır ve verinin nereden geldiğini bilmez:
/// `live()` ortak veritabanına, `local()` cihazdaki SwiftData deposuna bağlanır.
final class AppDependencies {

    // MARK: - Properties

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

    /// Bağımlılıklarla aynı süre yaşaması gereken nesneler.
    private var retained: [AnyObject] = []

    // MARK: - Init

    init(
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

    /// Gerçek uygulamanın bağımlılıkları: bütün telefonların paylaştığı Supabase veritabanı.
    static func live() -> AppDependencies {
        let client = Client()
        let gateway = SupabaseGateway(client: client, vault: KeychainSessionVault())
        let reminderScheduler = NotificationReminderScheduler()
        let venues = RemoteVenueRepository(gateway: gateway)
        let reservations = RemoteReservationRepository(gateway: gateway, venues: venues)
        let authService = RemoteAuthService(
            gateway: gateway,
            sessionStore: SessionStore(),
            reminderScheduler: reminderScheduler,
            activeReservationIds: { reservations.activeReservationIds }
        )
        // Başka bir telefondaki değişiklikte açık ekranlar ve (rol değiştiyse) sekmeler tazelenir.
        let monitor = RemoteChangeMonitor(gateway: gateway) {
            gateway.notifyChange()
            authService.refreshAccount()
        }
        monitor.start()

        let dependencies = AppDependencies(
            client: client,
            authService: authService,
            venueRepository: venues,
            reservationRepository: reservations,
            profileRepository: RemoteProfileRepository(gateway: gateway),
            weatherService: WeatherService(client: client),
            reminderScheduler: reminderScheduler,
            management: RemoteVenueManagementService(gateway: gateway, venues: venues),
            usesSampleData: true
        )
        dependencies.retained = [monitor]
        return dependencies
    }

    /// Sunucusuz çalışan sürüm: her şey cihazda SwiftData'dadır. Önizlemeler ve denemeler içindir.
    static func local(inMemory: Bool = true) -> AppDependencies {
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
            removedVenueProvider: { (try? venueStore.removedVenues()) ?? [] },
            simulator: OccupancySimulator()
        )
        let dependencies = AppDependencies(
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
        dependencies.retained = [container]
        return dependencies
    }
}
