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
        self.usesSampleData = usesSampleData
    }

    // MARK: - Factory

    /// Gerçek uygulamanın bağımlılıkları. `inMemory` önizlemeler ve testler içindir.
    static func live(inMemory: Bool = false) -> AppDependencies {
        let container = PersistenceController.makeContainer(inMemory: inMemory)
        let context = container.mainContext
        let venues = SampleVenues.all
        SampleDataSeeder.seedIfNeeded(context: context, venues: venues, now: .now)

        let client = Client()
        let session = SessionStore()
        let reminderScheduler = NotificationReminderScheduler()
        let authService = AuthService(
            accounts: SwiftDataAccountRepository(context: context),
            credentials: KeychainCredentialStore(),
            session: session,
            appleState: AppleIDStateChecker(),
            reminderScheduler: reminderScheduler
        )
        return AppDependencies(
            modelContainer: container,
            client: client,
            authService: authService,
            venueRepository: SampleVenueRepository(venues: venues),
            reservationRepository: SwiftDataReservationRepository(
                context: context,
                session: session,
                venues: venues,
                simulator: OccupancySimulator()
            ),
            profileRepository: SwiftDataProfileRepository(context: context, session: session),
            weatherService: WeatherService(client: client),
            reminderScheduler: reminderScheduler,
            usesSampleData: true
        )
    }
}
