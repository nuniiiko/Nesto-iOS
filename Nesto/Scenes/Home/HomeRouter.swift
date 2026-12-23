//
//  HomeRouter.swift
//  Nesto
//

import UIKit

/// Ana sayfanın navigasyonundan sorumlu router.
///
/// Gidebileceği ekranları protokollerle kazanır (`VenueDetailRoutable`, `TablesRoutable`...);
/// geçişlerin kodu o ekranların router dosyalarında bir kez yazılıdır.
final class HomeRouter: BaseRouter, VenueDetailRoutable, TablesRoutable, CheckInRoutable, DeskSessionRoutable, TabRoutable {

    // MARK: - Module

    /// Ana sayfa modülünü kurar: Router -> ViewModel -> View -> ViewController.
    static func createModule(dependencies: AppDependencies) -> UIViewController {
        let router = HomeRouter(dependencies: dependencies)
        let viewModel = HomeViewModel(router: router)
        let contentView = HomeView(viewModel: viewModel)
        return HomeViewController(contentView: contentView, viewModel: viewModel, title: "Nesto", hidesNavigationBar: true)
    }
}
