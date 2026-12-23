//
//  AdminPanelView.swift
//  Nesto
//

import SwiftUI

/// Yönetici paneli: bütün mekânlar, sahipleri ve giriş kodları.
struct AdminPanelView<ViewModel: AdminPanelViewModelInterface>: View {

    // MARK: - Properties

    @ObservedObject var viewModel: ViewModel
    @State private var assigningVenue: ManagedVenue?
    @State private var deletingVenue: ManagedVenue?
    @State private var ownerEmail = ""

    // MARK: - Body

    var body: some View {
        Group {
            switch viewModel.state {
            case .loading:
                LoadingBlocksView(heights: [80, 120, 120])
                    .padding(Spacing.three)
                    .frame(maxHeight: .infinity, alignment: .top)
            case .failed(let message):
                ErrorStateView(message: message, retry: viewModel.retry)
                    .padding(Spacing.three)
                    .frame(maxHeight: .infinity, alignment: .top)
            case .loaded(let venues):
                content(venues)
            }
        }
        .background(NestoColor.background)
        .alert(
            "Sahip ata",
            isPresented: Binding(get: { assigningVenue != nil }, set: { if !$0 { assigningVenue = nil } }),
            presenting: assigningVenue
        ) { venue in
            TextField("ornek@eposta.com", text: $ownerEmail)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
                .autocorrectionDisabled()
            Button("Ata") { viewModel.assignOwner(email: ownerEmail, to: venue) }
            Button("Vazgeç", role: .cancel) { }
        } message: { venue in
            Text("\(venue.item.venue.name) için işletme sahibinin e-postası. Sahibin önce uygulamada hesap açmış olması gerekir.")
        }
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

    // MARK: - Content

    private func content(_ venues: [ManagedVenue]) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.three) {
                SectionHeader(
                    title: "Firmalar",
                    subtitle: "\(venues.count) mekân. Bir firmayı düzenleyebilir, silebilir ya da sahibini atayabilirsin."
                )
                NestoButton(title: "Firma ekle", fillsWidth: true, action: viewModel.didTapAddVenue)
                ForEach(venues) { venue in
                    row(venue)
                }
            }
            .padding(Spacing.three)
        }
    }

    private func row(_ managed: ManagedVenue) -> some View {
        let venue = managed.item.venue
        return VStack(alignment: .leading, spacing: Spacing.two) {
            Text(venue.name)
                .nestoFont(.name)
                .foregroundStyle(NestoColor.text)
            Text("\(venue.type.title) · \(venue.district) · \(managed.item.tables.count) masa")
                .nestoFont(.small)
                .foregroundStyle(NestoColor.textSecondary)
            Label("Giriş kodu: \(venue.checkInCode)", systemImage: "qrcode")
                .nestoFont(.small)
                .foregroundStyle(NestoColor.textSecondary)
            HStack {
                Label(managed.ownerEmail ?? "Sahibi atanmadı", systemImage: "person.crop.circle")
                    .nestoFont(.smallStrong)
                    .foregroundStyle(managed.ownerEmail == nil ? NestoColor.textSecondary : NestoColor.text)
                Spacer()
                Button(managed.ownerEmail == nil ? "Sahip ata" : "Değiştir") {
                    ownerEmail = managed.ownerEmail ?? ""
                    assigningVenue = managed
                }
                .nestoFont(.smallStrong)
            }
            VenueManageButtons(
                onEdit: { viewModel.didTapEdit(managed) },
                onDelete: { deletingVenue = managed }
            )
        }
        .padding(Spacing.three)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(NestoColor.surface, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
    }
}
