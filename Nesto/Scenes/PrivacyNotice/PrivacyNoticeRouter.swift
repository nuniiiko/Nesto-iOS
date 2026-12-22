//
//  PrivacyNoticeRouter.swift
//  Nesto
//

import UIKit

// MARK: - PrivacyNoticeRoutable

/// KVKK aydınlatma metnini açabilen router'ların sözleşmesi (giriş, kayıt, profil).
protocol PrivacyNoticeRoutable: RouterProtocol { }

extension PrivacyNoticeRoutable {

    /// - Parameter onAcknowledge: Verilirse metnin altında "Okudum, anladım" düğmesi çıkar.
    func presentPrivacyNotice(onAcknowledge: (() -> Void)? = nil) {
        present(to: PrivacyNoticeRouter.createModule(dependencies: dependencies, onAcknowledge: onAcknowledge))
    }
}

// MARK: - PrivacyNoticeRouter

final class PrivacyNoticeRouter: BaseRouter {

    // MARK: - Module

    static func createModule(dependencies: AppDependencies, onAcknowledge: (() -> Void)?) -> UIViewController {
        let router = PrivacyNoticeRouter(dependencies: dependencies)
        let viewModel = PrivacyNoticeViewModel(router: router, onAcknowledge: onAcknowledge)
        let contentView = PrivacyNoticeView(viewModel: viewModel)
        return PrivacyNoticeViewController(contentView: contentView, viewModel: viewModel, title: "Aydınlatma Metni")
    }

    // MARK: - Navigation

    func close() {
        dismiss()
    }
}
