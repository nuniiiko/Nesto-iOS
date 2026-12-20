//
//  DayRibbonView.swift
//  Nesto
//

import SwiftUI

/// Masanın açılıştan kapanışa günü: dolu saatler koyu, seçilen aralık lamba sarısı.
struct DayRibbonView: View {

    let open: MinuteRange
    let busy: [MinuteRange]
    let selection: MinuteRange?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.one) {
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    ForEach(busy, id: \.self) { interval in
                        segment(interval, width: proxy.size.width)
                            .fill(NestoColor.busy)
                    }
                    if let selection {
                        segment(selection, width: proxy.size.width)
                            .fill(NestoColor.lamp)
                            .shadow(color: Color(hex: 0xFFCD64, opacity: 0.6), radius: 10)
                    }
                }
            }
            .frame(height: 40)
            .background(NestoColor.sunken)
            .clipShape(RoundedRectangle(cornerRadius: Radius.medium, style: .continuous))
            .animation(.easeInOut(duration: 0.25), value: selection)

            HStack {
                Text(TimeText.clock(open.start))
                Spacer()
                Text(TimeText.clock(open.end))
            }
            .nestoFont(.small)
            .monospacedDigit()
            .foregroundStyle(NestoColor.textSecondary)

            Text(busy.isEmpty ? "Bu masa gün boyu boş." : "Dolu saatler: \(busy.map(TimeText.range).joined(separator: ", "))")
                .nestoFont(.small)
                .monospacedDigit()
                .foregroundStyle(NestoColor.textSecondary)
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: - Helpers

    private func segment(_ range: MinuteRange, width: CGFloat) -> some Shape {
        let length = CGFloat(open.duration)
        let x = CGFloat(range.start - open.start) / length * width
        let segmentWidth = CGFloat(range.duration) / length * width
        return Rectangle().path(in: CGRect(x: x, y: 0, width: segmentWidth, height: 40))
    }
}
