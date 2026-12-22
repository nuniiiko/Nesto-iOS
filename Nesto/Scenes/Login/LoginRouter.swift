//
//  LoginRouter.swift
//  Nesto
//

import UIKit

final class LoginRouter: BaseRouter, PrivacyNoticeRoutable {

    // MARK: - Module

    static func createModule(dependencies: AppDependencies) -> UIViewController {
        let router = LoginRouter(dependencies: dependencies)
        let viewModel = LoginViewModel(router: router)
        let contentView = LoginView(viewModel: viewModel)
        return LoginViewController(contentView: contentView, viewModel: viewModel, title: "Giriş yap", hidesNavigationBar: true)
    }

    // MARK: - Navigation

    func showSignUp() {
        push(to: SignUpRouter.createModule(dependencies: dependencies))
    }
}
