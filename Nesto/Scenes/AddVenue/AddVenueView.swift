//
//  AddVenueView.swift
//  Nesto
//

import SwiftUI

/// Yöneticinin yeni mekân (firma) eklediği form.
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

            Section("Çalışma saatleri (her gün)") {
                Stepper("Açılış: \(TimeText.clock(viewModel.draft.openHour * 60))", value: $viewModel.draft.openHour, in: 0...23)
                Stepper("Kapanış: \(TimeText.clock(viewModel.draft.closeHour * 60))", value: $viewModel.draft.closeHour, in: 1...24)
            }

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

            Section {
                Button {
                    viewModel.didTapSave()
                } label: {
                    HStack {
                        Spacer()
                        if viewModel.isSaving {
                            ProgressView()
                        } else {
                            Text("Firmayı ekle").fontWeight(.semibold)
                        }
                        Spacer()
                    }
                }
                .disabled(viewModel.validationMessage != nil || viewModel.isSaving)
            } footer: {
                if let message = viewModel.validationMessage {
                    Text(message).foregroundStyle(NestoColor.danger)
                }
            }
        }
        .alert(
            "Firma eklenemedi",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            ),
            actions: { Button("Tamam", role: .cancel) { } },
            message: { Text(viewModel.errorMessage ?? "") }
        )
    }
}
