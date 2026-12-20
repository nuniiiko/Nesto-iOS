//
//  StateViews.swift
//  Nesto
//

import SwiftUI

// MARK: - LoadingBlocksView

/// İçeriğin yerini tutan bloklar. İçeriğin kabaca şeklini gösterdiği için
/// ortada dönen bir göstergeden daha az sarsıcıdır.
struct LoadingBlocksView: View {

    let heights: [CGFloat]
    @State private var isDimmed = false

    var body: some View {
        VStack(spacing: Spacing.three) {
            ForEach(Array(heights.enumerated()), id: \.offset) { _, height in
                RoundedRectangle(cornerRadius: Radius.medium, style: .continuous)
                    .fill(NestoColor.sunken)
                    .frame(height: height)
            }
        }
        .opacity(isDimmed ? 0.55 : 1)
        .animation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true), value: isDimmed)
        .onAppear { isDimmed = true }
        .accessibilityElement()
        .accessibilityLabel("Yükleniyor")
    }
}

// MARK: - MessageStateView

/// Boş liste ve "bulunamadı" durumları.
struct MessageStateView: View {

    let title: String
    let message: String
    var actionTitle: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.two) {
            Text(title)
                .nestoFont(.heading)
                .foregroundStyle(NestoColor.text)
            Text(message)
                .nestoFont(.body)
                .foregroundStyle(NestoColor.textSecondary)
            if let actionTitle, let action {
                NestoButton(title: actionTitle, variant: .secondary, action: action)
                    .padding(.top, Spacing.two)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Spacing.five)
    }
}

// MARK: - ErrorStateView

/// Yükleme hatası; her zaman yeniden deneme imkânı verir.
struct ErrorStateView: View {

    var message = "Bağlantını kontrol edip yeniden dene."
    let retry: () -> Void

    var body: some View {
        MessageStateView(title: "Bilgiler yüklenemedi", message: message, actionTitle: "Yeniden dene", action: retry)
    }
}

// MARK: - SectionHeader

/// Bölüm başlığı ve isteğe bağlı açıklaması.
struct SectionHeader: View {

    let title: String
    var subtitle: String?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.half) {
            Text(title)
                .nestoFont(.heading)
                .foregroundStyle(NestoColor.text)
                .accessibilityAddTraits(.isHeader)
            if let subtitle {
                Text(subtitle)
                    .nestoFont(.body)
                    .foregroundStyle(NestoColor.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - SampleDataNotice

/// Backend bağlanana kadar verinin gerçek olmadığını açıkça söyler.
struct SampleDataNotice: View {

    let text: String
    var isVisible = true

    var body: some View {
        if isVisible {
            Label {
                Text(text)
            } icon: {
                Image(systemName: "info.circle")
            }
            .nestoFont(.small)
            .foregroundStyle(NestoColor.textSecondary)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
