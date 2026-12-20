//
//  GlassModifiers.swift
//  Nesto
//

import SwiftUI

// MARK: - View + Glass

extension View {

    /// iOS 26'da Liquid Glass, önceki sürümlerde buzlu cam malzemesi uygular.
    ///
    /// Sürüm kontrolü tek bir yerde yapılır; ekranlar `#available` yazmadan cam yüzey kullanır.
    @ViewBuilder
    func nestoGlass<S: Shape>(in shape: S, tint: Color? = nil, isInteractive: Bool = false) -> some View {
        if #available(iOS 26.0, *) {
            glassEffect(.regular.tint(tint).interactive(isInteractive), in: shape)
        } else {
            background(.ultraThinMaterial, in: shape)
                .background(tint.map { shape.fill($0.opacity(0.35)) })
                .overlay(shape.stroke(Color.white.opacity(0.18), lineWidth: 0.5))
                .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
        }
    }

    /// Ana eylemi her zaman ulaşılabilir tutan, içeriğin üstünde yüzen cam alt çubuk.
    func nestoBottomBar<Bar: View>(isVisible: Bool = true, @ViewBuilder content: () -> Bar) -> some View {
        let bar = content()
        return safeAreaInset(edge: .bottom, spacing: 0) {
            if isVisible {
                VStack(alignment: .leading, spacing: Spacing.snug) { bar }
                    .padding(Spacing.three)
                    .frame(maxWidth: Metrics.maxContentWidth, alignment: .leading)
                    .nestoGlass(in: RoundedRectangle(cornerRadius: Radius.sheet, style: .continuous))
                    .padding(.horizontal, Spacing.snug)
                    .padding(.bottom, Spacing.two)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
    }
}

// MARK: - NestoGlassGroup

/// Yan yana duran cam yüzeyleri tek bir cam kütlesi gibi birleştirir (iOS 26).
struct NestoGlassGroup<Content: View>: View {

    var spacing: CGFloat = Spacing.snug
    @ViewBuilder let content: Content

    var body: some View {
        if #available(iOS 26.0, *) {
            GlassEffectContainer(spacing: spacing) { content }
        } else {
            content
        }
    }
}

// MARK: - PressableButtonStyle

/// Kart ve satırlar için hafif basılma geri bildirimi.
struct PressableButtonStyle: ButtonStyle {

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.75 : 1)
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == PressableButtonStyle {
    static var pressable: PressableButtonStyle { PressableButtonStyle() }
}
