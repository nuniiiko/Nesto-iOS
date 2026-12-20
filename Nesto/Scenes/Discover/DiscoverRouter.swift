//
//  DiscoverRouter.swift
//  Nesto
//

import UIKit

// MARK: - DiscoverModuleInput

/// Keşfet modülüne dışarıdan (ana sayfadan) filtre aktarmanın sözleşmesi.
protocol DiscoverModuleInput: AnyObject {
    func apply(features: Set<TableFeature>)
}

// MARK: - DiscoverRouter

/// Keşfet ekranının navigasyonundan sorumlu router.
final class DiscoverRouter: BaseRouter, VenueDetailRoutable {

    // MARK: - Module

    /// Modülü kurar. Sekme denetleyicisi filtre aktarabilsin diye `input` da döndürülür.
    static func createModule(dependencies: AppDependencies) -> (viewController: UIViewController, input: DiscoverModuleInput) {
        let router = DiscoverRouter(dependencies: dependencies)
        let viewModel = DiscoverViewModel(router: router)
        let contentView = DiscoverView(viewModel: viewModel)
        let viewController = DiscoverViewController(contentView: contentView, viewModel: viewModel, title: "Keşfet", largeTitle: true)
        return (viewController, viewModel)
    }
}
