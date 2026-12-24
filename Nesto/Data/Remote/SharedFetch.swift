//
//  SharedFetch.swift
//  Nesto
//

import Foundation

/// Aynı anda ya da art arda istenen veriyi tek istekle getirir.
///
/// Ana sayfa altı mekânın doluluğunu ayrı ayrı sorar; hepsi aynı yanıtı paylaşır.
/// Kopya birkaç saniye yaşar ve veri değişince (`generation`) hemen geçersiz olur.
final class SharedFetch<Value: Sendable> {

    // MARK: - Properties

    private let lifetime: TimeInterval
    private var latest: (generation: Int, startedAt: Date, task: Task<Value, Error>)?

    // MARK: - Init

    init(lifetime: TimeInterval = 3) {
        self.lifetime = lifetime
    }

    // MARK: - Fetching

    func value(generation: Int, _ load: @escaping @MainActor () async throws -> Value) async throws -> Value {
        if let latest, latest.generation == generation, Date().timeIntervalSince(latest.startedAt) < lifetime {
            return try await latest.task.value
        }
        // Ekran kapanıp isteği bırakırsa yanıtı bekleyen diğer ekranlar etkilenmez.
        let task = Task { try await load() }
        latest = (generation, Date(), task)
        do {
            return try await task.value
        } catch {
            if latest?.task == task { latest = nil }
            throw error
        }
    }
}
