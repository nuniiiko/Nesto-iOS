//
//  SignUpRouter.swift
//  Nesto
//

import UIKit

final class SignUpRouter: BaseRouter, PrivacyNoticeRoutable {

    // MARK: - Module

    static func createModule(dependencies: AppDependencies) -> UIViewController {
        let router = SignUpRouter(dependencies: dependencies)
        let viewModel = SignUpViewModel(router: router)
        let contentView = SignUpView(viewModel: viewModel)
        return SignUpViewController(contentView: contentView, viewModel: viewModel, title: "Hesap oluştur")
    }

    // MARK: - Navigation

    /// "Zaten hesabın var mı?" bağlantısı giriş ekranına döner.
    func showSignIn() {
        pop()
    }
}
