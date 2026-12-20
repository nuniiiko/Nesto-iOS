//
//  VenueDetailRouter.swift
//  Nesto
//

import UIKit

// MARK: - VenueDetailRoutable

/// Mekân detayına gidebilen router'ların sözleşmesi.
///
/// Varsayılan implementasyon sayesinde ana sayfa, keşfet ve rezervasyonlar
/// aynı geçişi tekrar yazmadan kullanır.
protocol VenueDetailRoutable: RouterProtocol {
    func showVenueDetail(venueId: String, features: Set<TableFeature>)
}

extension VenueDetailRoutable {

    func showVenueDetail(venueId: String, features: Set<TableFeature> = []) {
        push(to: VenueDetailRouter.createModule(dependencies: dependencies, venueId: venueId, features: features))
    }
}

// MARK: - VenueDetailRouter

final class VenueDetailRouter: BaseRouter, TablesRoutable {

    // MARK: - Module

    static func createModule(dependencies: AppDependencies, venueId: String, features: Set<TableFeature>) -> UIViewController {
        let router = VenueDetailRouter(dependencies: dependencies)
        let viewModel = VenueDetailViewModel(router: router, venueId: venueId, features: features)
        let contentView = VenueDetailView(viewModel: viewModel)
        return VenueDetailViewController(contentView: contentView, viewModel: viewModel, hidesTabBar: true)
    }
}
