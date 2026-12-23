//
//  ReserveView.swift
//  Nesto
//

import SwiftUI

/// Gün ve saat seçimi; rezervasyon tamamlanınca masanın lambası yanar.
struct ReserveView<ViewModel: ReserveViewModelInterface>: View {

    // MARK: - Properties

    @ObservedObject var viewModel: ViewModel

    // MARK: - Body

    var body: some View {
        Group {
            switch viewModel.venue {
            case .loading:
                LoadingBlocksView(heights: [56, 44, 64, 44])
                    .padding(Spacing.three)
                    .frame(maxHeight: .infinity, alignment: .top)
            case .failed(let message):
                ErrorStateView(message: message, retry: viewModel.retry)
                    .padding(Spacing.three)
                    .frame(maxHeight: .infinity, alignment: .top)
            case .loaded(nil):
                MessageStateView(title: "Masa bulunamadı", message: "Bu masa artık rezervasyona açık değil.")
                    .padding(Spacing.three)
                    .frame(maxHeight: .infinity, alignment: .top)
            case .loaded(let value?):
                switch viewModel.phase {
                case .choosing:
                    chooser(venue: value.item.venue, table: value.table)
                case .confirmed(let details, let remindersScheduled):
                    ReserveConfirmationView(
                        details: details,
                        now: viewModel.now,
                        isReschedule: viewModel.context.isReschedule,
                        remindersScheduled: remindersScheduled,
                        syncStatus: viewModel.syncStatus,
                        action: viewModel.didTapShowReservations
                    )
                    .transition(.opacity)
                }
            }
        }
        .background(NestoColor.background)
        .animation(.easeInOut(duration: 0.35), value: viewModel.phase)
        .alert(
            "Rezervasyon yapılamadı",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            ),
            actions: { Button("Tamam", role: .cancel) { } },
            message: { Text(viewModel.errorMessage ?? "") }
        )
    }

    // MARK: - Chooser

    private func chooser(venue: Venue, table: VenueTable) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.four) {
                VStack(alignment: .leading, spacing: Spacing.half) {
                    Text("\(venue.name), masa \(table.number)")
                        .nestoFont(.heading)
                        .foregroundStyle(NestoColor.text)
                    Text(TableFeature.ordered(Set(table.features)).map(\.title).joined(separator: " · "))
                        .nestoFont(.small)
                        .foregroundStyle(NestoColor.textSecondary)
                }

                VStack(alignment: .leading, spacing: Spacing.snug) {
                    SectionHeader(title: "Gün")
                    ChipRow {
                        ForEach(viewModel.days) { day in
                            ChipView(
                                title: day.title,
                                isSelected: day == viewModel.selectedDay,
                                accessibilityText: day.open == nil ? "\(day.title), kapalı" : nil
                            ) {
                                viewModel.selectDay(day)
                            }
                            .disabled(day.open == nil)
                            .opacity(day.open == nil ? 0.4 : 1)
                        }
                    }
                }

                timeSection

                Text(EarlyLeavePolicy.explanation)
                    .nestoFont(.small)
                    .foregroundStyle(NestoColor.textSecondary)
            }
            .padding(Spacing.three)
        }
        .nestoBottomBar(isVisible: viewModel.selection != nil) {
            if let selection = viewModel.selection {
                HStack(spacing: Spacing.three) {
                    VStack(alignment: .leading, spacing: Spacing.half) {
                        Text(TimeText.range(selection))
                            .nestoFont(.name)
                            .monospacedDigit()
                            .foregroundStyle(NestoColor.text)
                        Text("\(viewModel.selectedDay?.title ?? ""), \(TimeText.duration(selection.duration))")
                            .nestoFont(.small)
                            .foregroundStyle(NestoColor.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    NestoButton(
                        title: viewModel.context.isReschedule ? "Saati güncelle" : "Masayı ayır",
                        isLoading: viewModel.isSubmitting,
                        action: viewModel.submit
                    )
                }
            }
        }
        .animation(.spring(duration: 0.35), value: viewModel.selection)
    }

    // MARK: - Time

    @ViewBuilder
    private var timeSection: some View {
        if let open = viewModel.selectedDay?.open {
            switch viewModel.busy {
            case .loading:
                LoadingBlocksView(heights: [64, 44, 44])
            case .failed(let message):
                ErrorStateView(message: message, retry: viewModel.retry)
            case .loaded(let busy):
                VStack(alignment: .leading, spacing: Spacing.four) {
                    DayRibbonView(open: open, busy: busy, selection: viewModel.selection)

                    if viewModel.startOptions.isEmpty {
                        MessageStateView(
                            title: "Bu gün boş saat kalmadı",
                            message: "Masa gün boyu dolu ya da günün saatleri geçti. Başka bir gün seç."
                        )
                    } else {
                        timeChips(
                            title: "Başlangıç",
                            options: viewModel.startOptions,
                            selected: viewModel.selectedStart,
                            select: viewModel.selectStart
                        )
                        if let start = viewModel.selectedStart {
                            timeChips(
                                title: "Bitiş",
                                options: viewModel.endOptions,
                                selected: viewModel.selectedEnd,
                                subtitle: { "\(TimeText.duration($0 - start))" },
                                select: viewModel.selectEnd
                            )
                        }
                    }
                }
            }
        } else {
            MessageStateView(title: "Mekân bu iki hafta kapalı", message: "Başka bir mekâna göz at.")
        }
    }

    private func timeChips(
        title: String,
        options: [Int],
        selected: Int?,
        subtitle: ((Int) -> String)? = nil,
        select: @escaping (Int) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: Spacing.snug) {
            SectionHeader(title: title)
            ChipRow {
                ForEach(options, id: \.self) { minute in
                    ChipView(
                        title: subtitle.map { "\(TimeText.clock(minute)) · \($0(minute))" } ?? TimeText.clock(minute),
                        isSelected: minute == selected
                    ) {
                        select(minute)
                    }
                }
            }
        }
    }
}

// MARK: - ReserveConfirmationView

/// Rezervasyon tamamlandığında gösterilen sahne: masanın lambası yanar.
private struct ReserveConfirmationView: View {

    let details: ReservationDetails
    let now: Date
    let isReschedule: Bool
    let remindersScheduled: Bool
    let syncStatus: SyncStatus
    let action: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.four) {
                DeskSceneView(isOn: true, delay: 0.4)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: Spacing.two) {
                    Text(isReschedule ? "Saatin güncellendi." : "Lamban yandı, masan ayrıldı.")
                        .nestoFont(.title)
                        .foregroundStyle(NestoColor.text)
                    Text("Masaya vardığında girişteki QR kodu okut. Başlangıçtan sonra 30 dakika içinde giriş yapmazsan masa başkasına açılır.")
                        .nestoFont(.body)
                        .foregroundStyle(NestoColor.textSecondary)
                }

                ReservationTicketView(details: details, now: now)

                VStack(alignment: .leading, spacing: Spacing.two) {
                    statusRow(
                        symbol: remindersScheduled ? "bell.badge" : "bell.slash",
                        text: remindersScheduled
                            ? "Başlamadan 30 dakika önce ve girişi unutursan 10 dakika sonra hatırlatacağız."
                            : "Bildirimler kapalı; hatırlatma kurulmadı. Profilden açabilirsin."
                    )
                    if let text = syncStatus.text {
                        statusRow(symbol: syncSymbol, text: text)
                    }
                }
            }
            .padding(Spacing.three)
        }
        .nestoBottomBar {
            NestoButton(title: "Rezervasyonlarıma git", fillsWidth: true, action: action)
        }
    }

    private var syncSymbol: String {
        switch syncStatus {
        case .synced: return "checkmark.icloud"
        case .failed: return "exclamationmark.icloud"
        case .idle, .syncing: return "icloud.and.arrow.up"
        }
    }

    private func statusRow(symbol: String, text: String) -> some View {
        Label {
            Text(text)
                .nestoFont(.small)
                .foregroundStyle(NestoColor.textSecondary)
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(NestoColor.primary)
        }
    }
}
