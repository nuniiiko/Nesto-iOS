//
//  AddVenueView.swift
//  Nesto
//

import SwiftUI

/// Firma ekleme ve düzenleme formu.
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

            hoursSection

            if !viewModel.isEditing {
                tablesSection
                ownerSection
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
                    Text("Masalar, kat planı ve giriş kodu aynı kalır.")
                }
            }
        }
        .alert(
            viewModel.isEditing ? "Değişiklikler kaydedilemedi" : "Firma eklenemedi",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            ),
            actions: { Button("Tamam", role: .cancel) { } },
            message: { Text(viewModel.errorMessage ?? "") }
        )
    }

    // MARK: - Sections

    private var hoursSection: some View {
        Section {
            if viewModel.isEditing {
                Toggle("Mevcut saatleri koru", isOn: $viewModel.draft.keepsCurrentHours)
            }
            if !viewModel.draft.keepsCurrentHours {
                Stepper("Açılış: \(TimeText.clock(viewModel.draft.openHour * 60))", value: $viewModel.draft.openHour, in: 0...23)
                Stepper("Kapanış: \(TimeText.clock(viewModel.draft.closeHour * 60))", value: $viewModel.draft.closeHour, in: 1...24)
            }
        } header: {
            Text("Çalışma saatleri")
        } footer: {
            if !viewModel.draft.keepsCurrentHours {
                Text("Bu saatler haftanın her günü geçerli olur.")
            }
        }
    }

    private var tablesSection: some View {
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
    }

    private var ownerSection: some View {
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
