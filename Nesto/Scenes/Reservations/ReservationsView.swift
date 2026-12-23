//
//  ReservationsView.swift
//  Nesto
//

import SwiftUI

/// Yaklaşan ve geçmiş rezervasyonlar; iptal, saat değiştirme, giriş ve silme buradan yapılır.
struct ReservationsView<ViewModel: ReservationsViewModelInterface>: View {

    // MARK: - Properties

    @ObservedObject var viewModel: ViewModel

    // MARK: - Body

    var body: some View {
        content
            .background(NestoColor.background)
            .confirmationDialog(
                "Rezervasyon iptal edilsin mi?",
                isPresented: Binding(
                    get: { viewModel.pendingCancellation != nil },
                    set: { if !$0 { viewModel.pendingCancellation = nil } }
                ),
                titleVisibility: .visible,
                presenting: viewModel.pendingCancellation
            ) { _ in
                Button("Rezervasyonu iptal et", role: .destructive, action: viewModel.confirmCancel)
                Button("Vazgeç", role: .cancel) { }
            } message: { details in
                Text("\(details.venueName), masa \(details.tableNumber) başkalarına açılacak.")
            }
            .alert(
                "İşlem yapılamadı",
                isPresented: Binding(
                    get: { viewModel.errorMessage != nil },
                    set: { if !$0 { viewModel.errorMessage = nil } }
                ),
                actions: { Button("Tamam", role: .cancel) { } },
                message: { Text(viewModel.errorMessage ?? "") }
            )
    }

    // MARK: - Content

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .loading:
            LoadingBlocksView(heights: [220, 72, 72])
                .padding(Spacing.three)
                .frame(maxHeight: .infinity, alignment: .top)
        case .failed(let message):
            ErrorStateView(message: message, retry: viewModel.retry)
                .padding(Spacing.three)
                .frame(maxHeight: .infinity, alignment: .top)
        case .loaded(let groups):
            if groups.active.isEmpty && groups.past.isEmpty {
                MessageStateView(
                    title: "Henüz rezervasyonun yok",
                    message: "Bir mekân seç, boş masanın lambasını yak.",
                    actionTitle: "Mekânları keşfet",
                    action: viewModel.didTapDiscover
                )
                .padding(Spacing.three)
                .frame(maxHeight: .infinity, alignment: .top)
            } else {
                list(active: groups.active, past: groups.past)
            }
        }
    }

    // MARK: - List

    private func list(active: [ReservationDetails], past: [ReservationDetails]) -> some View {
        List {
            Section {
                if active.isEmpty {
                    Text("Yaklaşan rezervasyonun yok.")
                        .nestoFont(.body)
                        .foregroundStyle(NestoColor.textSecondary)
                        .listRowBackground(Color.clear)
                } else {
                    ForEach(active) { details in
                        ActiveReservationRow(
                            details: details,
                            now: viewModel.now,
                            canModify: viewModel.canModify(details),
                            canCheckIn: viewModel.canCheckIn(details),
                            onCheckIn: viewModel.didTapCheckIn,
                            onSession: { viewModel.didTapSession(details) },
                            onReschedule: { viewModel.didTapReschedule(details) },
                            onCancel: { viewModel.requestCancel(details) },
                            onVenue: { viewModel.didTapVenue(details) }
                        )
                        .listRowInsets(EdgeInsets(top: Spacing.two, leading: Spacing.three, bottom: Spacing.three, trailing: Spacing.three))
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    }
                }
            } header: {
                sectionTitle("Yaklaşan")
            }

            if !past.isEmpty {
                Section {
                    ForEach(past) { details in
                        PastReservationRow(details: details, now: viewModel.now)
                            .listRowBackground(NestoColor.surface)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    viewModel.delete(details)
                                } label: {
                                    Label("Sil", systemImage: "trash")
                                }
                            }
                    }
                } header: {
                    sectionTitle("Geçmiş")
                } footer: {
                    Text("Silmek için sola kaydır.")
                        .nestoFont(.small)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .refreshable { await viewModel.refresh() }
    }

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .nestoFont(.heading)
            .foregroundStyle(NestoColor.text)
            .textCase(nil)
            .padding(.leading, -Spacing.three + Spacing.one)
    }
}

// MARK: - ActiveReservationRow

/// Yaklaşan rezervasyon: bilet görünümü ve altında işlemler.
private struct ActiveReservationRow: View {

    let details: ReservationDetails
    let now: Date
    let canModify: Bool
    let canCheckIn: Bool
    let onCheckIn: () -> Void
    let onSession: () -> Void
    let onReschedule: () -> Void
    let onCancel: () -> Void
    let onVenue: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.snug) {
            Button(action: onVenue) {
                ReservationTicketView(details: details, now: now)
            }
            .buttonStyle(.pressable)
            .accessibilityHint("Mekânı açar")

            HStack(spacing: Spacing.two) {
                Text(details.status.title)
                    .nestoFont(.smallStrong)
                    .foregroundStyle(details.status == .checkedIn ? NestoColor.primary : NestoColor.textSecondary)
                Spacer()
                CountdownView(reservation: details.reservation)
            }

            NestoGlassGroup {
                HStack(spacing: Spacing.two) {
                    if details.status == .checkedIn {
                        NestoButton(title: "Oturumu göster", fillsWidth: true, action: onSession)
                    }
                    if canCheckIn {
                        NestoButton(title: "QR ile giriş", fillsWidth: true, action: onCheckIn)
                    }
                    if canModify {
                        NestoButton(title: "Saati değiştir", variant: .secondary, fillsWidth: !canCheckIn, action: onReschedule)
                        NestoButton(title: "İptal et", variant: .danger, action: onCancel)
                    }
                }
            }
        }
    }
}

// MARK: - PastReservationRow

/// Geçmiş rezervasyonun sade satırı.
private struct PastReservationRow: View {

    let details: ReservationDetails
    let now: Date

    var body: some View {
        let texts = details.timeTexts(now: now)
        HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: Spacing.half) {
                Text(details.venueName)
                    .nestoFont(.bodyStrong)
                    .foregroundStyle(NestoColor.text)
                Text("\(texts.day), \(texts.hours) · masa \(details.tableNumber)")
                    .nestoFont(.small)
                    .foregroundStyle(NestoColor.textSecondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: Spacing.half) {
                Text(details.reservation.earlyLeaveFee == nil ? details.status.title : "Erken bitirildi")
                    .nestoFont(.smallStrong)
                    .foregroundStyle(details.status == .noShow ? NestoColor.danger : NestoColor.textSecondary)
                if let fee = details.reservation.earlyLeaveFee {
                    Text("\(TimeText.price(fee)) ceza")
                        .nestoFont(.small)
                        .foregroundStyle(NestoColor.danger)
                }
            }
        }
        .padding(.vertical, Spacing.one)
        .accessibilityElement(children: .combine)
    }
}
