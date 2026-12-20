//
//  ViewState.swift
//  Nesto
//

import Foundation

/// Bir ekran parçasının veri durumu.
///
/// Her ekranda ayrı `isLoading`, `error`, `data` değişkenleri tutmak yerine tek bir
/// enum kullanılır; böylece "hem yükleniyor hem hata" gibi imkânsız durumlar oluşamaz.
enum ViewState<Value> {
    case loading
    case loaded(Value)
    case failed(String)

    // MARK: - Helpers

    /// Yüklenmiş değer; diğer durumlarda `nil`.
    var value: Value? {
        if case .loaded(let value) = self { return value }
        return nil
    }

    /// Hata metni; diğer durumlarda `nil`.
    var errorMessage: String? {
        if case .failed(let message) = self { return message }
        return nil
    }

    /// Değeri dönüştürür, durumu korur.
    func map<Other>(_ transform: (Value) -> Other) -> ViewState<Other> {
        switch self {
        case .loading: return .loading
        case .loaded(let value): return .loaded(transform(value))
        case .failed(let message): return .failed(message)
        }
    }
}
