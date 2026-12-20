//
//  OpeningHoursView.swift
//  Nesto
//

import SwiftUI

/// Haftalık çalışma saatleri; bugün kalın yazılır.
struct OpeningHoursView: View {

    let hours: WeeklyHours
    let today: String

    /// Liste Pazartesi'den başlar.
    private let weekFromMonday = [1, 2, 3, 4, 5, 6, 0]

    var body: some View {
        let todayIndex = VenueClock.weekday(of: today)

        VStack(spacing: Spacing.one) {
            ForEach(weekFromMonday, id: \.self) { weekday in
                let isToday = weekday == todayIndex
                HStack {
                    Text(isToday ? "\(TimeText.weekdays[weekday]) (bugün)" : TimeText.weekdays[weekday])
                    Spacer()
                    Text(hours[weekday].map(TimeText.range) ?? "Kapalı")
                        .monospacedDigit()
                }
                .nestoFont(isToday ? .bodyStrong : .body)
                .foregroundStyle(isToday ? NestoColor.text : NestoColor.textSecondary)
                .accessibilityElement(children: .combine)
            }
        }
    }
}
