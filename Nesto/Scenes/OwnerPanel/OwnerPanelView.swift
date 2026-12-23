//
//  OwnerPanelView.swift
//  Nesto
//

import SwiftUI

/// İşletme paneli: sahibi olunan mekânların bugünkü rezervasyonları ve canlı sayaçları.
///
/// Rezervasyonu kimin yaptığı gösterilmez; işletme yalnızca masa, saat ve durumu görür.
struct OwnerPanelView<ViewModel: OwnerPanelViewModelInterface>: View {

    // MARK: - Properties

    @ObservedObject var viewModel: ViewModel

    // MARK: - Body

    var body: some View {
        Group {
            switch viewModel.state {
            case .loading:
                LoadingBlocksView(heights: [100, 140])
                    .padding(Spacing.three)
                    .frame(maxHeight: .infinity, alignment: .top)
            case .failed(let message):
                ErrorStateView(message: message, retry: viewModel.retry)
                    .padding(Spacing.three)
                    .frame(maxHeight: .infinity, alignment: .top)
            case .loaded(let venues) where venues.isEmpty:
                MessageStateView(
                    title: "Henüz mekânın yok",
                    message: "Yönetici sana bir mekân atadığında rezervasyonları burada görünecek."
                )
                .padding(Spacing.three)
                .frame(maxHeight: .infinity, alignment: .top)
            case .loaded(let venues):
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.five) {
                        ForEach(venues) { venue in
                            section(venue)
                        }
                    }
                    .padding(Spacing.three)
                }
                .refreshable { await viewModel.refresh() }
            }
        }
        .background(NestoColor.background)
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

    // MARK: - Sections

    private func section(_ owned: OwnedVenue) -> some View {
        let venue = owned.item.venue
        return VStack(alignment: .leading, spacing: Spacing.snug) {
            HStack(alignment: .top) {
                SectionHeader(
                    title: venue.name,
                    subtitle: "Bugün \(owned.today.count) rezervasyon · şu an \(owned.seatedCount) masa dolu"
                )
                Spacer()
                VenueActionsMenu(
                    venueName: venue.name,
                    deletionMessage: "Firma listelerden kalkar ve yeni rezervasyon alamaz. Başka firman yoksa hesabın kullanıcı hesabına döner.",
                    onEdit: { viewModel.didTapEdit(owned) },
                    onDelete: { viewModel.didConfirmDelete(owned) }
                )
            }
            Label("Giriş kodu: \(venue.checkInCode)", systemImage: "qrcode")
                .nestoFont(.small)
                .foregroundStyle(NestoColor.textSecondary)
            if owned.today.isEmpty {
                Text("Bugün için rezervasyon yok.")
                    .nestoFont(.body)
                    .foregroundStyle(NestoColor.textSecondary)
            } else {
                ForEach(owned.today) { details in
                    row(details)
                }
            }
        }
    }

    private func row(_ details: ReservationDetails) -> some View {
        VStack(alignment: .leading, spacing: Spacing.one) {
            HStack {
                Text("Masa \(details.tableNumber)")
                    .nestoFont(.bodyStrong)
                    .foregroundStyle(NestoColor.text)
                Spacer()
                Text(details.status.title)
                    .nestoFont(.smallStrong)
                    .foregroundStyle(details.status == .checkedIn ? NestoColor.primary : NestoColor.textSecondary)
            }
            Text(details.timeTexts(now: viewModel.now).hours)
                .nestoFont(.small)
                .foregroundStyle(NestoColor.textSecondary)
            if let fee = details.reservation.earlyLeaveFee, details.reservation.endedAt != nil {
                Text("Erken bitirildi · ceza \(fee) TL")
                    .nestoFont(.small)
                    .foregroundStyle(NestoColor.wine)
            } else if details.status.blocksTable {
                CountdownView(reservation: details.reservation)
            }
        }
        .padding(Spacing.three)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(NestoColor.surface, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
    }
}
