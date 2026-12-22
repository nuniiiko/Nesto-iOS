//
//  ProfileRouter.swift
//  Nesto
//

import UIKit

final class ProfileRouter: BaseRouter, PrivacyNoticeRoutable {

    // MARK: - Module

    static func createModule(dependencies: AppDependencies) -> UIViewController {
        let router = ProfileRouter(dependencies: dependencies)
        let viewModel = ProfileViewModel(router: router)
        let contentView = ProfileView(viewModel: viewModel)
        return ProfileViewController(contentView: contentView, viewModel: viewModel, title: "Profil", largeTitle: true)
    }

    // MARK: - Navigation

    /// Bildirim izni reddedildiyse tek yol uygulamanın Ayarlar sayfasıdır.
    func openSystemSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        UIApplication.shared.open(url)
    }
}
