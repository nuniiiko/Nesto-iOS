//
//  FloorPlanView.swift
//  Nesto
//

import SwiftUI

/// Mekânın 3D modelinden alınmış kuşbakışı planı.
///
/// Her masanın ışığı ayrı render edilmiş saydam bir katmandır: masa seçilince salon
/// hafifçe kararır ve o masanın lambası gerçek ışığıyla yanar.
struct FloorPlanView: View {

    // MARK: - Properties

    let summary: VenueSummary
    var selectedTableId: String?
    /// Filtreye uymayan masalar soluklaşır ama seçilebilir kalır.
    var isDimmed: (VenueTable) -> Bool = { _ in false }
    let onSelect: (VenueTable) -> Void

    private var selectedTable: VenueTable? {
        summary.tables.first { $0.id == selectedTableId }
    }

    // MARK: - Body

    var body: some View {
        Color.clear
            .aspectRatio(1, contentMode: .fit)
            .overlay {
                GeometryReader { proxy in
                    ZStack(alignment: .topLeading) {
                        Image(summary.venue.plan.assetName)
                            .resizable()
                            .scaledToFill()
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .accessibilityHidden(true)

                        if let selectedTable {
                            Color(hex: 0x10161E, opacity: 0.32)
                                .transition(.opacity)
                            Image(summary.venue.plan.lampAssetName(for: selectedTable))
                                .resizable()
                                .scaledToFill()
                                .frame(width: proxy.size.width, height: proxy.size.height)
                                .id(selectedTable.id)
                                .transition(.opacity)
                                .accessibilityHidden(true)
                        }

                        ForEach(summary.tables) { table in
                            PlanTableButton(
                                table: table,
                                isFree: summary.isTableFree(table.id),
                                isSelected: table.id == selectedTableId,
                                isDimmed: isDimmed(table),
                                canvas: proxy.size
                            ) {
                                onSelect(table)
                            }
                        }
                    }
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.large, style: .continuous))
            .animation(.easeInOut(duration: 0.35), value: selectedTableId)
            .sensoryFeedback(.selection, trigger: selectedTableId)
    }
}

// MARK: - PlanTableButton

/// Planın üstündeki dokunulabilir masa. Dokunma alanı masanın kendisidir; numara ortasında durur.
private struct PlanTableButton: View {

    let table: VenueTable
    let isFree: Bool
    let isSelected: Bool
    let isDimmed: Bool
    let canvas: CGSize
    let action: () -> Void

    var body: some View {
        let width = table.position.width / 100 * canvas.width
        let height = table.position.height / 100 * canvas.height

        Button(action: action) {
            ZStack {
                if !isFree && !isSelected {
                    RadialGradient(
                        colors: [Color(hex: 0x14191E, opacity: 0.72), Color(hex: 0x14191E, opacity: 0.55), .clear],
                        center: .center,
                        startRadius: 0,
                        endRadius: max(width, height) * 0.62
                    )
                }
                Text("\(table.number)")
                    .nestoFont(.smallStrong)
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? NestoColor.onLamp : isFree ? NestoColor.onWood : NestoColor.onRoomSecondary)
                    .frame(minWidth: 26, minHeight: 26)
                    .padding(.horizontal, 5)
                    .background(Capsule().fill(isSelected ? NestoColor.lamp : isFree ? NestoColor.onRoom : NestoColor.room))
                    .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
                    // Tek kişilik masada sandalye yalnızca alttadır; tabla biraz yukarıda kalır.
                    .padding(.bottom, table.capacity == 1 ? canvas.width * 0.04 : 0)
            }
            .frame(width: width, height: height)
            .contentShape(Rectangle())
        }
        .buttonStyle(.pressable)
        .opacity(isDimmed && !isSelected ? 0.3 : 1)
        .position(
            x: (table.position.x + table.position.width / 2) / 100 * canvas.width,
            y: (table.position.y + table.position.height / 2) / 100 * canvas.height
        )
        .accessibilityLabel("Masa \(table.number), \(table.capacity) kişilik, \(isFree ? "boş" : "dolu")")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
