//
//  ProfileRecord.swift
//  Nesto
//

import Foundation
import SwiftData

/// Kullanıcı profilinin cihazdaki kalıcı kaydı (SwiftData).
@Model
final class ProfileRecord {

    // MARK: - Properties

    var fullName: String
    var email: String
    var preferredFeaturesRaw: [String]

    // MARK: - Init

    init(profile: Profile) {
        fullName = profile.fullName
        email = profile.email
        preferredFeaturesRaw = TableFeature.ordered(profile.preferredFeatures).map(\.rawValue)
    }

    // MARK: - Mapping

    var profile: Profile {
        Profile(
            fullName: fullName,
            email: email,
            preferredFeatures: Set(preferredFeaturesRaw.compactMap(TableFeature.init(rawValue:)))
        )
    }
}
