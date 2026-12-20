//
//  ChipView.swift
//  Nesto
//

import SwiftUI

// MARK: - ChipView

/// Seçilebilir küçük etiket: filtreler, saatler, günler.
struct ChipView: View {

    // MARK: - Properties

    let title: String
    var symbolName: String?
    var isSelected = false
    var accessibilityText: String?
    let action: () -> Void

    // MARK: - Body

    var body: some View {
        Button(action: action) {
            HStack(spacing: Spacing.two) {
                if let symbolName {
                    Image(systemName: symbolName)
                        .font(.system(size: 15, weight: .medium))
                        .accessibilityHidden(true)
                }
                Text(title)
                    .nestoFont(.smallStrong)
                    .monospacedDigit()
            }
            .foregroundStyle(isSelected ? NestoColor.onPrimary : NestoColor.text)
            .padding(.horizontal, Spacing.snug)
            .frame(minHeight: Metrics.minTouchSize)
            .background(shape.fill(isSelected ? NestoColor.primary : NestoColor.surface))
            .overlay(shape.strokeBorder(isSelected ? NestoColor.primary : NestoColor.line, lineWidth: 1))
            .contentShape(shape)
        }
        .buttonStyle(.pressable)
        .sensoryFeedback(.selection, trigger: isSelected)
        .accessibilityLabel(accessibilityText ?? title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
    }
}

// MARK: - FeatureChip

extension ChipView {

    /// Masa özelliği için hazır etiket.
    init(feature: TableFeature, isSelected: Bool = false, action: @escaping () -> Void) {
        self.init(title: feature.title, symbolName: feature.symbolName, isSelected: isSelected, action: action)
    }
}

// MARK: - ChipRow

/// Ekranın iki kenarına kadar yatay kaydırılan etiket sırası.
struct ChipRow<Content: View>: View {

    @ViewBuilder let content: Content

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: Spacing.two) { content }
                .padding(.horizontal, Spacing.three)
        }
        .padding(.horizontal, -Spacing.three)
    }
}
