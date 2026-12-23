//
//  AddVenueView.swift
//  Nesto
//

import SwiftUI

/// Yeni mekân (firma) ekleme ve var olan mekânı düzenleme formu.
struct AddVenueView<ViewModel: AddVenueViewModelInterface>: View {

    // MARK: - Properties

    @ObservedObject var viewModel: ViewModel

    // MARK: - Body

    var body: some View {
        Form {
            Section("Firma") {
                TextField("Firma adı", text: $viewModel.draft.name)
                TextField("Semt", text: $viewModel.draft.district)
                TextField("Adres (isteğe bağlı)", text: $viewModel.draft.address)
                Picker("Tür", selection: $viewModel.draft.type) {
                    ForEach(VenueType.allCases) { type in
                        Text(type.title).tag(type)
                    }
                }
            }

            Section {
                Stepper("Açılış: \(TimeText.clock(viewModel.draft.openHour * 60))", value: $viewModel.draft.openHour, in: 0...23)
                Stepper("Kapanış: \(TimeText.clock(viewModel.draft.closeHour * 60))", value: $viewModel.draft.closeHour, in: 1...24)
            } header: {
                Text("Çalışma saatleri (her gün)")
            } footer: {
                if viewModel.isEditing {
                    Text("Saatleri değiştirirsen her gün aynı saatler geçerli olur. Dokunmazsan mevcut saatler korunur.")
                }
            }

            if !viewModel.isEditing {
                tablesAndOwner
            }

            Section {
                Button {
                    viewModel.didTapSave()
                } label: {
                    HStack {
                        Spacer()
                        if viewModel.isSaving {
                            ProgressView()
                        } else {
                            Text(viewModel.isEditing ? "Değişiklikleri kaydet" : "Firmayı ekle").fontWeight(.semibold)
                        }
                        Spacer()
                    }
                }
                .disabled(viewModel.validationMessage != nil || viewModel.isSaving)
            } footer: {
                if let message = viewModel.validationMessage {
                    Text(message).foregroundStyle(NestoColor.danger)
                } else if viewModel.isEditing {
                    Text("Masalar, kat planı ve giriş kodu değişmez; mevcut rezervasyonlar etkilenmez.")
                }
            }
        }
        .alert(
            viewModel.isEditing ? "Kaydedilemedi" : "Firma eklenemedi",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            ),
            actions: { Button("Tamam", role: .cancel) { } },
            message: { Text(viewModel.errorMessage ?? "") }
        )
    }

    // MARK: - Sections

    /// Yalnızca yeni firma eklerken: masa sayısı, özellikler ve sahip.
    @ViewBuilder
    private var tablesAndOwner: some View {
        Section {
            Stepper("Masa sayısı: \(viewModel.draft.tableCount)", value: $viewModel.draft.tableCount, in: VenueDraft.tableRange)
            ForEach(TableFeature.allCases) { feature in
                Toggle(isOn: Binding(get: { viewModel.isFeatureOn(feature) }, set: { _ in viewModel.toggleFeature(feature) })) {
                    Label(feature.title, systemImage: feature.symbolName)
                }
            }
        } header: {
            Text("Masalar")
        } footer: {
            Text("Seçilen özellikler bütün masalarda olur. Kat planı masalardan çizilir.")
        }

        Section {
            TextField("Sahip e-postası (isteğe bağlı)", text: $viewModel.draft.ownerEmail)
                .textInputAutocapitalization(.never)
                .keyboardType(.emailAddress)
                .autocorrectionDisabled()
        } header: {
            Text("İşletme sahibi")
        } footer: {
            Text("Sahibin uygulamada hesabı olmalı. Boş bırakırsan sahibi sonra panelden atayabilirsin.")
        }
    }
}
