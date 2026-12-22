//
//  PasswordRulesView.swift
//  Nesto
//

import SwiftUI

/// Şifre kurallarının listesi. Kullanıcı yazdıkça karşılanan kurallar işaretlenir.
struct PasswordRulesView: View {

    let password: String

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.one) {
            ForEach(PasswordRule.allCases, id: \.self) { rule in
                let isMet = rule.isSatisfied(by: password)
                Label {
                    Text(rule.title)
                } icon: {
                    Image(systemName: isMet ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(isMet ? NestoColor.primary : NestoColor.busy)
                }
                .nestoFont(.small)
                .foregroundStyle(isMet ? NestoColor.text : NestoColor.textSecondary)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(rule.title)
                .accessibilityValue(isMet ? "Karşılandı" : "Karşılanmadı")
            }
        }
        .animation(.easeOut(duration: 0.15), value: password)
    }
}
