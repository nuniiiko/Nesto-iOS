//
//  NestoButton.swift
//  Nesto
//

import SwiftUI

/// Uygulamanın tek buton bileşeni.
///
/// iOS 26'da sistemin Liquid Glass buton stillerini (`.glassProminent`, `.glass`),
/// önceki sürümlerde aynı hiyerarşiyi koruyan düz bir stili kullanır.
struct NestoButton: View {

    // MARK: - Variant

    enum Variant {
        /// Ekrandaki ana eylem.
        case primary
        /// İkincil eylem.
        case secondary
        /// Geri alınamayan eylem (iptal, silme).
        case danger
    }

    // MARK: - Properties

    let title: String
    var variant: Variant = .primary
    var isLoading = false
    var fillsWidth = false
    let action: () -> Void

    // MARK: - Body

    var body: some View {
        Button(action: action) {
            ZStack {
                Text(title)
                    .nestoFont(.bodyStrong)
                    .multilineTextAlignment(.center)
                    .opacity(isLoading ? 0 : 1)
                if isLoading {
                    ProgressView()
                }
            }
            .frame(maxWidth: fillsWidth ? .infinity : nil)
        }
        .modifier(NestoButtonChrome(variant: variant))
        .disabled(isLoading)
        .accessibilityLabel(title)
    }
}

// MARK: - NestoButtonChrome

/// Butonun görünümü. Sürüm kontrolü yalnızca burada yapılır.
private struct NestoButtonChrome: ViewModifier {

    let variant: NestoButton.Variant

    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            switch variant {
            case .primary:
                content
                    .buttonStyle(.glassProminent)
                    .tint(NestoColor.primary)
                    .foregroundStyle(NestoColor.onPrimary)
                    .controlSize(.large)
            case .secondary:
                content
                    .buttonStyle(.glass)
                    .foregroundStyle(NestoColor.text)
                    .controlSize(.large)
            case .danger:
                content
                    .buttonStyle(.glass)
                    .foregroundStyle(NestoColor.danger)
                    .controlSize(.large)
            }
        } else {
            content.buttonStyle(FallbackButtonStyle(variant: variant))
        }
    }
}

// MARK: - FallbackButtonStyle

/// iOS 26 öncesi buton görünümü.
private struct FallbackButtonStyle: ButtonStyle {

    let variant: NestoButton.Variant
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(foreground)
            .padding(.vertical, Spacing.snug)
            .padding(.horizontal, variant == .danger ? Spacing.two : Spacing.four)
            .frame(minHeight: Metrics.minTouchSize + Spacing.one)
            .background(background, in: RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
    }

    private var foreground: Color {
        switch variant {
        case .primary: return NestoColor.onPrimary
        case .secondary: return NestoColor.text
        case .danger: return NestoColor.danger
        }
    }

    private var background: Color {
        switch variant {
        case .primary: return NestoColor.primary
        case .secondary: return NestoColor.sunken
        case .danger: return .clear
        }
    }
}
