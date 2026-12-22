//
//  ProfileRecord.swift
//  Nesto
//

import Foundation
import SwiftData

/// Hesaba ait masa tercihlerinin kalıcı kaydı (SwiftData).
///
/// Ad ve e-posta hesabın kendisinde (`AccountRecord`) tutulur; burada tekrar edilmez.
@Model
final class ProfileRecord {

    // MARK: - Properties

    /// Eski sürümden kalan, hesaba bağlı olmayan kayıtlar boş kimlikle gelir.
    var accountId: String = ""
    var preferredFeaturesRaw: [String]

    // MARK: - Init

    init(accountId: String, preferredFeatures: Set<TableFeature>) {
        self.accountId = accountId
        preferredFeaturesRaw = TableFeature.ordered(preferredFeatures).map(\.rawValue)
    }

    // MARK: - Mapping

    var preferredFeatures: Set<TableFeature> {
        get { Set(preferredFeaturesRaw.compactMap(TableFeature.init(rawValue:))) }
        set { preferredFeaturesRaw = TableFeature.ordered(newValue).map(\.rawValue) }
    }
}
