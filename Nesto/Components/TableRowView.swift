//
//  TableRowView.swift
//  Nesto
//

import SwiftUI

/// Masa listesindeki satır: numara, kapasite, ne zamana kadar boş/dolu ve özellikler.
struct TableRowView: View {

    let summary: VenueSummary
    let table: VenueTable
    let isSelected: Bool
    let isPreferred: Bool
    let action: () -> Void

    var body: some View {
        let isFree = summary.isTableFree(table.id)
        let features = table.features.map(\.title).joined(separator: ", ")

        Button(action: action) {
            HStack(spacing: Spacing.three) {
                Text("\(table.number)")
                    .nestoFont(.heading)
                    .foregroundStyle(isSelected ? NestoColor.onLamp : isFree ? NestoColor.onWood : NestoColor.textSecondary)
                    .frame(width: 52, height: 52)
                    .background(
                        RoundedRectangle(cornerRadius: Radius.small, style: .continuous)
                            .fill(isSelected ? NestoColor.lamp : isFree ? NestoColor.wood : NestoColor.sunken)
                    )
                    .shadow(color: isSelected ? Color(hex: 0xFFCD64, opacity: 0.55) : .clear, radius: 10, y: 4)

                VStack(alignment: .leading, spacing: Spacing.half) {
                    Text("\(table.capacity) kişilik")
                        .nestoFont(.bodyStrong)
                        .foregroundStyle(NestoColor.text)
                    Text(summary.availabilityText(for: table))
                        .nestoFont(.small)
                        .foregroundStyle(isFree ? NestoColor.primary : NestoColor.textSecondary)
                    if !features.isEmpty {
                        Text(features)
                            .nestoFont(.small)
                            .foregroundStyle(NestoColor.textSecondary)
                    }
                    if isPreferred {
                        Text("Tercihlerine uyuyor")
                            .nestoFont(.smallStrong)
                            .foregroundStyle(NestoColor.text)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .multilineTextAlignment(.leading)

                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(NestoColor.text)
                }
            }
            .padding(.vertical, Spacing.snug)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
