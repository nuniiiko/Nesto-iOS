//
//  PersistenceController.swift
//  Nesto
//

import Foundation
import SwiftData

/// SwiftData kapsayıcısını kurar.
enum PersistenceController {

    /// Kalıcı kapsayıcı; `inMemory` önizlemeler ve testler içindir.
    ///
    /// Disk üzerindeki depo açılamazsa (ör. bozuk dosya) uygulama çökmek yerine
    /// geçici bellek deposuyla açılır; veri o oturumla sınırlı kalır.
    static func makeContainer(inMemory: Bool) -> ModelContainer {
        let schema = Schema([AccountRecord.self, ReservationRecord.self, ProfileRecord.self, VenueRecord.self])
        do {
            let configuration = inMemory
                ? ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
                : ModelConfiguration(schema: schema, url: try storeURL())
            return try ModelContainer(for: schema, configurations: configuration)
        } catch {
            print("SwiftData deposu açılamadı, bellek deposu kullanılıyor:", error)
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            // Bellek deposu disk erişimi gerektirmediği için burada başarısız olmaz.
            return try! ModelContainer(for: schema, configurations: fallback)
        }
    }

    /// `Application Support/Nesto.store`. Klasör ilk açılışta henüz yoktur; önce oluşturulur.
    private static func storeURL() throws -> URL {
        let directory = URL.applicationSupportDirectory
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appending(path: "Nesto.store")
    }
}
