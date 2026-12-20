//
//  CheckInView.swift
//  Nesto
//

import SwiftUI

/// Mekân girişindeki QR kodu okutup masaya giriş yapma.
///
/// Kamera yoksa (simülatör) ya da izin verilmediyse kod elle yazılabilir;
/// her iki yol da aynı doğrulamadan geçer.
struct CheckInView<ViewModel: CheckInViewModelInterface>: View {

    // MARK: - Properties

    @ObservedObject var viewModel: ViewModel
    @FocusState private var isCodeFocused: Bool

    // MARK: - Body

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Spacing.four) {
                switch viewModel.phase {
                case .scanning, .validating:
                    scanner
                    manualEntry
                case .success(let details):
                    success(details)
                case .failure(let failure):
                    failureView(failure)
                }
            }
            .padding(Spacing.three)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(NestoColor.background)
        .animation(.easeInOut(duration: 0.3), value: viewModel.phase)
        .sensoryFeedback(trigger: viewModel.phase) { _, phase in
            switch phase {
            case .success: return .success
            case .failure: return .error
            default: return nil
            }
        }
    }

    // MARK: - Scanner

    @ViewBuilder
    private var scanner: some View {
        VStack(alignment: .leading, spacing: Spacing.snug) {
            Text("Mekân girişindeki kodu çerçeveye getir.")
                .nestoFont(.body)
                .foregroundStyle(NestoColor.textSecondary)

            ZStack {
                switch viewModel.camera {
                case .allowed:
                    QRScannerView(onScan: viewModel.handleScanned)
                case .unknown:
                    ProgressView()
                case .denied:
                    cameraMessage(
                        symbol: "camera.fill",
                        text: "Kamera izni verilmedi. Ayarlar'dan izin verebilir ya da kodu aşağıya yazabilirsin.",
                        actionTitle: "Ayarlar'ı aç",
                        action: viewModel.didTapSettings
                    )
                case .unavailable:
                    cameraMessage(
                        symbol: "camera.metering.unknown",
                        text: "Bu cihazda kamera yok. Girişteki kısa kodu aşağıya yazabilirsin."
                    )
                }
                if viewModel.phase == .validating {
                    ProgressView()
                        .controlSize(.large)
                        .padding(Spacing.four)
                        .nestoGlass(in: RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
                }
            }
            .frame(maxWidth: .infinity)
            .aspectRatio(1, contentMode: .fit)
            .background(NestoColor.room)
            .clipShape(RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
            .overlay {
                if viewModel.camera == .allowed {
                    RoundedRectangle(cornerRadius: Radius.large, style: .continuous)
                        .strokeBorder(NestoColor.lamp, lineWidth: 3)
                        .padding(Spacing.five + Spacing.three)
                        .accessibilityHidden(true)
                }
            }
        }
    }

    private func cameraMessage(symbol: String, text: String, actionTitle: String? = nil, action: (() -> Void)? = nil) -> some View {
        VStack(spacing: Spacing.three) {
            Image(systemName: symbol)
                .font(.system(size: 36))
                .foregroundStyle(NestoColor.onRoomSecondary)
            Text(text)
                .nestoFont(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(NestoColor.onRoom)
            if let actionTitle, let action {
                NestoButton(title: actionTitle, variant: .secondary, action: action)
            }
        }
        .padding(Spacing.four)
    }

    // MARK: - Manual Entry

    private var manualEntry: some View {
        VStack(alignment: .leading, spacing: Spacing.snug) {
            SectionHeader(title: "Kodu elle yaz", subtitle: "Kodun altındaki kısa yazı, örneğin NESTO-SATIR.")
            HStack(spacing: Spacing.two) {
                TextField("NESTO-…", text: $viewModel.manualCode)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .submitLabel(.go)
                    .focused($isCodeFocused)
                    .onSubmit(viewModel.submitManualCode)
                    .padding(Spacing.snug)
                    .frame(minHeight: Metrics.minTouchSize)
                    .background(NestoColor.sunken, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
                NestoButton(title: "Giriş yap", isLoading: viewModel.phase == .validating) {
                    isCodeFocused = false
                    viewModel.submitManualCode()
                }
                .disabled(viewModel.manualCode.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
    }

    // MARK: - Results

    private func success(_ details: ReservationDetails) -> some View {
        VStack(alignment: .leading, spacing: Spacing.four) {
            DeskSceneView(isOn: true, delay: 0.2)
                .clipShape(RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: Spacing.two) {
                Text("Hoş geldin, masan seni bekliyor.")
                    .nestoFont(.title)
                    .foregroundStyle(NestoColor.text)
                Text("Giriş kaydedildi. İyi çalışmalar!")
                    .nestoFont(.body)
                    .foregroundStyle(NestoColor.textSecondary)
            }
            ReservationTicketView(details: details, now: viewModel.now)
            NestoButton(title: "Tamam", fillsWidth: true, action: viewModel.didTapClose)
        }
    }

    private func failureView(_ failure: CheckInFailure) -> some View {
        VStack(alignment: .leading, spacing: Spacing.three) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 40))
                .foregroundStyle(NestoColor.danger)
                .accessibilityHidden(true)
            Text(failure.title)
                .nestoFont(.title)
                .foregroundStyle(NestoColor.text)
            Text(failure.message)
                .nestoFont(.body)
                .foregroundStyle(NestoColor.textSecondary)
            NestoGlassGroup {
                HStack(spacing: Spacing.two) {
                    NestoButton(title: "Yeniden okut", fillsWidth: true, action: viewModel.scanAgain)
                    NestoButton(title: "Kapat", variant: .secondary, action: viewModel.didTapClose)
                }
            }
        }
        .padding(.top, Spacing.four)
    }
}
