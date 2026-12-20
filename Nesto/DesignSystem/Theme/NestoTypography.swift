//
//  NestoTypography.swift
//  Nesto
//

import CoreText
import SwiftUI
import UIKit

/// Yazı stilleri. Başlıklar Familjen Grotesk, gövde metni sistem yazı tipidir (San Francisco).
///
/// Bütün stiller Dynamic Type ile büyür: özel yazı tipi `relativeTo`, sistem yazı tipi
/// metin stilleriyle ölçeklenir.
enum NestoTypography {
    case hero
    case title
    case heading
    case name
    case body
    case bodyStrong
    case small
    case smallStrong

    // MARK: - Font Names

    static let displayBold = "FamiljenGrotesk-Bold"
    static let displaySemiBold = "FamiljenGrotesk-SemiBold"

    // MARK: - Properties

    var font: Font {
        switch self {
        case .hero: return .custom(Self.displayBold, size: 40, relativeTo: .largeTitle)
        case .title: return .custom(Self.displayBold, size: 28, relativeTo: .title)
        case .heading: return .custom(Self.displayBold, size: 21, relativeTo: .title3)
        case .name: return .custom(Self.displaySemiBold, size: 19, relativeTo: .headline)
        case .body: return .callout
        case .bodyStrong: return .callout.weight(.semibold)
        case .small: return .subheadline
        case .smallStrong: return .subheadline.weight(.semibold)
        }
    }

    /// Büyük başlıklarda harfler biraz sıkılaştırılır.
    var tracking: CGFloat {
        switch self {
        case .hero: return -1
        case .title: return -0.4
        case .heading: return -0.2
        default: return 0
        }
    }

    /// Navigation bar'daki büyük başlık.
    static var largeTitleUIFont: UIFont {
        let base = UIFont(name: displayBold, size: 34) ?? .systemFont(ofSize: 34, weight: .bold)
        return UIFontMetrics(forTextStyle: .largeTitle).scaledFont(for: base)
    }
}

// MARK: - View + Typography

extension View {

    /// Metne Nesto yazı stilini uygular.
    func nestoFont(_ style: NestoTypography) -> some View {
        font(style.font).tracking(style.tracking)
    }
}

// MARK: - FontRegistrar

/// Uygulamayla gelen yazı tiplerini çalışma anında kaydeder.
///
/// Info.plist'e `UIAppFonts` yazmak yerine bu yol seçildi; proje Info.plist'i
/// build ayarlarından ürettiği için ek dosya gerekmez.
enum FontRegistrar {

    static func registerBundledFonts() {
        let urls = Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? []
        for url in urls {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}
