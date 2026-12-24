//
//  RemoteProfileRepository.swift
//  Nesto
//

import Combine
import Foundation

/// Oturum açmış hesabın profilini ortak veritabanından okur; tercihler hesapla birlikte her telefona gelir.
final class RemoteProfileRepository: ProfileRepositoryProtocol {

    // MARK: - Properties

    private let gateway: SupabaseGateway
    private let changeSubject = PassthroughSubject<Void, Never>()

    var changes: AnyPublisher<Void, Never> {
        changeSubject.eraseToAnyPublisher()
    }

    // MARK: - Init

    init(gateway: SupabaseGateway) {
        self.gateway = gateway
    }

    // MARK: - ProfileRepositoryProtocol

    func profile() async throws -> Profile {
        let remote: RemoteProfile = try await gateway.call("my_profile")
        gateway.updateProfile(remote)
        return Profile(
            account: remote.account,
            preferredFeatures: Set(remote.preferredFeatures.compactMap(TableFeature.init(rawValue:)))
        )
    }

    func updatePreferredFeatures(_ features: Set<TableFeature>) async throws {
        let names = TableFeature.ordered(features).map(\.rawValue)
        let remote: RemoteProfile = try await gateway.call("update_my_features", RemoteArguments.Features(p_features: names))
        gateway.updateProfile(remote)
        changeSubject.send()
    }
}
