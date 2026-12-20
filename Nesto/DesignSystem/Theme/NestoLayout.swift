//
//  NestoLayout.swift
//  Nesto
//

import CoreGraphics

/// Boşluk ölçüleri. Ekranlarda sabit sayı yerine bu token'lar kullanılır.
enum Spacing {
    static let half: CGFloat = 2
    static let one: CGFloat = 4
    static let two: CGFloat = 8
    static let snug: CGFloat = 12
    static let three: CGFloat = 16
    static let four: CGFloat = 24
    static let five: CGFloat = 32
    static let six: CGFloat = 64
}

/// Köşe yarıçapları.
enum Radius {
    static let small: CGFloat = 6
    static let medium: CGFloat = 12
    static let large: CGFloat = 20
    static let sheet: CGFloat = 28
}

/// Sabit ölçüler.
enum Metrics {
    /// iOS'un önerdiği en küçük dokunma alanı.
    static let minTouchSize: CGFloat = 44
    static let maxContentWidth: CGFloat = 640
}
