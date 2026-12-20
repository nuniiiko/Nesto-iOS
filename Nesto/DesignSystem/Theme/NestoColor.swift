//
//  NestoColor.swift
//  Nesto
//

import SwiftUI
import UIKit

/// Nesto'nun renk token'ları. Renkler yalnızca burada tanımlanır.
///
/// Ana fikir çalışma masası lambasıdır: soğuk taş ve grafit yüzeyler, ahşap masalar;
/// eylemler mavi, kategoriler bordo. Tereyağı sarısı (`lamp`) yalnızca ışıktır:
/// kullanıcının kendi masasını ve seçtiği saati gösterir, başka yerde kullanılmaz.
enum NestoColor {

    // MARK: - Surfaces

    static let background = dynamic(light: 0xE8EBEC, dark: 0x14181B)
    static let surface = dynamic(light: 0xF8F7F3, dark: 0x1E2429)
    static let sunken = dynamic(light: 0xD9DEE0, dark: 0x2A3137)
    static let line = dynamic(light: 0xC2C9CD, dark: 0x3A434A)

    // MARK: - Text

    static let text = dynamic(light: 0x1A2025, dark: 0xF1EFE9)
    static let textSecondary = dynamic(light: 0x4E5962, dark: 0xA8B2BA)

    // MARK: - Accents

    static let primary = dynamic(light: 0x234B70, dark: 0x9CC0E2)
    static let onPrimary = dynamic(light: 0xF8F7F3, dark: 0x0F2233)
    static let wine = dynamic(light: 0x6E1F35, dark: 0xE39AAD)
    static let busy = dynamic(light: 0xA3ADB4, dark: 0x5F6B74)
    static let danger = dynamic(light: 0xB23A1E, dark: 0xFF9C80)

    // MARK: - Room

    /// Salon: kroki, lamba sahnesi ve biletler. İki modda da grafittir.
    static let room = dynamic(light: 0x242B31, dark: 0x232A30)
    static let roomRaised = dynamic(light: 0x323B43, dark: 0x333D45)
    static let roomLine = fixed(0x47525B)
    static let onRoom = fixed(0xF4F1E9)
    static let onRoomSecondary = fixed(0xAEB8C0)
    static let wood = fixed(0xD9BE96)
    static let onWood = fixed(0x2A2118)
    static let lamp = fixed(0xFFDD8A)
    static let onLamp = fixed(0x2E2408)

    // MARK: - Light

    /// Lambanın ahşap masaya düşen ışığı: lambanın durduğu üst kenardan yayılır.
    static let litDesk = RadialGradient(
        colors: [Color(hex: 0xFFF4D2), Color(hex: 0xFFE09A), Color(hex: 0xD9BE96), Color(hex: 0xC4A67C)],
        center: UnitPoint(x: 0.74, y: 0),
        startRadius: 0,
        endRadius: 340
    )

    /// Lambası sönük masa.
    static let darkDesk = LinearGradient(
        colors: [Color(hex: 0x5F5140), Color(hex: 0x4A3F33)],
        startPoint: .top,
        endPoint: .bottom
    )

    // MARK: - UIKit

    static let backgroundUIColor = UIColor.nesto(light: 0xE8EBEC, dark: 0x14181B)
    static let primaryUIColor = UIColor.nesto(light: 0x234B70, dark: 0x9CC0E2)

    // MARK: - Helpers

    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(uiColor: .nesto(light: light, dark: dark))
    }

    private static func fixed(_ hex: UInt32) -> Color {
        Color(hex: hex)
    }
}

// MARK: - Color + Hex

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

// MARK: - UIColor + Nesto

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }

    /// Açık ve koyu modda farklı değer alan renk.
    static func nesto(light: UInt32, dark: UInt32) -> UIColor {
        UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        }
    }
}
