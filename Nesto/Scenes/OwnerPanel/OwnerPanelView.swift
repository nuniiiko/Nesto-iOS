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
    @State private var deletingVenue: OwnedVenue?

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
        .confirmationDialog(
            "Firma silinsin mi?",
            isPresented: Binding(get: { deletingVenue != nil }, set: { if !$0 { deletingVenue = nil } }),
            titleVisibility: .visible,
            presenting: deletingVenue
        ) { venue in
            Button("\(venue.item.venue.name) firmasını sil", role: .destructive) { viewModel.didConfirmDelete(venue) }
            Button("Vazgeç", role: .cancel) { }
        } message: { _ in
            Text("Firma uygulamadan kaldırılır ve kullanıcılar artık rezervasyon yapamaz. Yaklaşan rezervasyon varsa silinemez.")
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

    // MARK: - Sections

    private func section(_ owned: OwnedVenue) -> some View {
        let venue = owned.item.venue
        return VStack(alignment: .leading, spacing: Spacing.snug) {
            SectionHeader(
                title: venue.name,
                subtitle: "Bugün \(owned.today.count) rezervasyon · şu an \(owned.seatedCount) kişi masasında"
            )
            Label("Giriş kodu: \(venue.checkInCode)", systemImage: "qrcode")
                .nestoFont(.small)
                .foregroundStyle(NestoColor.textSecondary)
            VenueManageButtons(
                onEdit: { viewModel.didTapEdit(owned) },
                onDelete: { deletingVenue = owned }
            )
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
