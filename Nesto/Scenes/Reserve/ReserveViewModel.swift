//
//  ReserveViewModel.swift
//  Nesto
//

import Combine
import Foundation
import NestoNetwork

// MARK: - ReserveViewModelInterface

protocol ReserveViewModelInterface: BaseViewModelProtocol {
    var context: ReserveContext { get }
    /// `loaded(nil)`: mekân ya da masa bulunamadı.
    var venue: ViewState<(item: VenueWithTables, table: VenueTable)?> { get }
    var days: [ReserveDay] { get }
    var selectedDay: ReserveDay? { get }
    var busy: ViewState<[MinuteRange]> { get }
    var startOptions: [Int] { get }
    var endOptions: [Int] { get }
    var selectedStart: Int? { get }
    var selectedEnd: Int? { get }
    var selection: MinuteRange? { get }
    var phase: ReservePhase { get }
    var syncStatus: SyncStatus { get }
    var isSubmitting: Bool { get }
    var errorMessage: String? { get set }
    var now: Date { get }
    var phasePublisher: AnyPublisher<ReservePhase, Never> { get }

    func selectDay(_ day: ReserveDay)
    func selectStart(_ minute: Int)
    func selectEnd(_ minute: Int)
    func submit()
    func retry()
    func didTapShowReservations()
}

// MARK: - ReserveViewModel

final class ReserveViewModel: BaseViewModel<ReserveRouter>, ReserveViewModelInterface {

    // MARK: - Published Properties

    @Published private(set) var venue: ViewState<(item: VenueWithTables, table: VenueTable)?> = .loading
    @Published private(set) var days: [ReserveDay] = []
    @Published private(set) var selectedDay: ReserveDay?
    @Published private(set) var busy: ViewState<[MinuteRange]> = .loading
    @Published private(set) var selectedStart: Int?
    @Published private(set) var selectedEnd: Int?
    @Published private(set) var phase: ReservePhase = .choosing
    @Published private(set) var syncStatus: SyncStatus = .idle
    @Published private(set) var isSubmitting = false
    @Published var errorMessage: String?
    @Published private(set) var now = Date()

    // MARK: - Properties

    let context: ReserveContext
    private var busyTask: Task<Void, Never>?

    // MARK: - Init

    init(router: ReserveRouter, context: ReserveContext) {
        self.context = context
        super.init(router: router)
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        loadVenue()
    }

    // MARK: - Derived

    var phasePublisher: AnyPublisher<ReservePhase, Never> {
        $phase.eraseToAnyPublisher()
    }

    private var item: VenueWithTables? { (venue.value ?? nil)?.item }

    /// Bugün seçiliyse geçmiş dilimler gösterilmez.
    private var earliestMinute: Int {
        guard let item, let selectedDay else { return 0 }
        let local = VenueClock.localTime(of: now, offsetMinutes: item.venue.utcOffsetMinutes)
        guard selectedDay.dateKey == local.dateKey else { return 0 }
        let slot = Availability.slotMinutes
        return (local.minutes + slot - 1) / slot * slot
    }

    var startOptions: [Int] {
        guard let open = selectedDay?.open, let busy = busy.value else { return [] }
        return Availability.startOptions(open: open, busy: busy, earliest: earliestMinute)
    }

    var endOptions: [Int] {
        guard let open = selectedDay?.open, let busy = busy.value, let selectedStart else { return [] }
        return Availability.endOptions(open: open, busy: busy, start: selectedStart)
    }

    var selection: MinuteRange? {
        guard let selectedStart, let selectedEnd else { return nil }
        return MinuteRange(start: selectedStart, end: selectedEnd)
    }

    // MARK: - Actions

    func selectDay(_ day: ReserveDay) {
        guard day.open != nil, day != selectedDay else { return }
        selectedDay = day
        selectedStart = nil
        selectedEnd = nil
        loadBusy()
    }

    func selectStart(_ minute: Int) {
        selectedStart = minute
        // Varsayılan süre iki saat; o kadar boşluk yoksa mümkün olan en uzun süre.
        let options = endOptions
        selectedEnd = options.first { $0 - minute >= 120 } ?? options.last
    }

    func selectEnd(_ minute: Int) {
        selectedEnd = minute
    }

    func submit() {
        guard let item, let selectedDay, let selection, !isSubmitting else { return }
        let offset = item.venue.utcOffsetMinutes
        let startsAt = VenueClock.instant(of: LocalTime(dateKey: selectedDay.dateKey, minutes: selection.start), offsetMinutes: offset)
        let endsAt = startsAt.addingTimeInterval(TimeInterval(selection.duration * 60))
        let repository = dependencies.reservationRepository
        let context = context
        let now = Date()

        isSubmitting = true
        Task { [weak self] in
            do {
                let details: ReservationDetails
                switch context {
                case .new(let venueId, let tableId):
                    details = try await repository.create(
                        NewReservation(venueId: venueId, tableId: tableId, startsAt: startsAt, endsAt: endsAt), now: now
                    )
                case .reschedule(let old):
                    details = try await repository.reschedule(old.id, startsAt: startsAt, endsAt: endsAt, now: now)
                }
                await self?.didSave(details)
            } catch {
                guard let self else { return }
                self.isSubmitting = false
                self.errorMessage = Self.message(for: error)
                // Masa bu arada dolmuş olabilir; saatler tazelenir.
                self.loadBusy()
            }
        }
    }

    func retry() {
        loadVenue()
    }

    func didTapShowReservations() {
        router.finishAndShowReservations()
    }

    // MARK: - Saving

    private func didSave(_ details: ReservationDetails) async {
        let scheduler = dependencies.reminderScheduler
        // Saat değişince eski hatırlatmalar yerine yenileri kurulur.
        scheduler.cancelReminders(for: details.id)
        // Bildirim izni, ilk kez değer ürettiği anda (rezervasyon yapılınca) istenir.
        let isAllowed = await scheduler.requestAuthorizationIfNeeded()
        let scheduled = isAllowed ? await scheduler.scheduleReminders(for: details, now: Date()) : false

        isSubmitting = false
        phase = .confirmed(details, remindersScheduled: scheduled)
        if !context.isReschedule {
            sync(details)
        }
    }

    /// Yeni rezervasyonu sunucuya (POST) bildirir ve dönen kimliği yerel kayda ekler.
    private func sync(_ details: ReservationDetails) {
        let client = dependencies.client
        let repository = dependencies.reservationRepository
        let request = ReservationSyncRequest(payload: ReservationSyncBody(details: details))

        syncStatus = .syncing
        Task { [weak self] in
            do {
                let response: ReservationSyncResponse = try await client.send(request: request)
                try await repository.attachRemoteId(response.id, to: details.id)
                self?.syncStatus = .synced(remoteId: response.id)
            } catch {
                self?.syncStatus = .failed
            }
        }
    }

    // MARK: - Loading

    private func loadVenue() {
        let venues = dependencies.venueRepository
        let context = context
        load({ try await venues.venue(id: context.venueId) }) { [weak self] state in
            guard let self else { return }
            self.venue = state.map { item in
                guard let item, let table = item.tables.first(where: { $0.id == context.tableId }) else { return nil }
                return (item, table)
            }
            if let item = self.item {
                self.prepareDays(for: item)
            }
        }
    }

    /// Önümüzdeki iki haftanın günleri; saat değiştirilirken rezervasyonun kendi günü seçili gelir.
    private func prepareDays(for item: VenueWithTables) {
        now = Date()
        let today = VenueClock.localTime(of: now, offsetMinutes: item.venue.utcOffsetMinutes).dateKey
        days = (0..<Availability.bookingWindowDays).map { offset in
            let dateKey = VenueClock.addDays(today, offset)
            return ReserveDay(
                dateKey: dateKey,
                title: TimeText.day(dateKey, today: today),
                open: Availability.hours(item.venue.hours, on: dateKey)
            )
        }

        var initialDay = days.first { $0.open != nil }
        if case .reschedule(let details) = context {
            initialDay = days.first { $0.dateKey == details.localRange.dateKey } ?? initialDay
        }
        selectedDay = initialDay
        loadBusy { [weak self] in
            guard let self, case .reschedule(let details) = self.context else { return }
            let range = details.localRange.range
            if self.startOptions.contains(range.start) {
                self.selectedStart = range.start
                self.selectedEnd = self.endOptions.contains(range.end) ? range.end : self.endOptions.last
            }
        }
    }

    /// Seçili günün, bu masaya ait dolu aralıklarını yükler.
    private func loadBusy(completion: (() -> Void)? = nil) {
        guard let item, let selectedDay else { return }
        busyTask?.cancel()
        let repository = dependencies.reservationRepository
        let context = context
        now = Date()
        busyTask = load({
            try await repository.busyIntervals(for: item, on: selectedDay.dateKey, excluding: context.excludedReservationId)
        }) { [weak self] state in
            guard let self else { return }
            self.busy = state.map { intervals in
                intervals.filter { $0.tableId == context.tableId }.map(\.range)
            }
            if state.value != nil {
                completion?()
            }
        }
    }
}
