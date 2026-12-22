//
//  AppRouter.swift
//  Nesto
//

import Combine
import UIKit

/// Pencerenin kök ekranını oturuma göre seçen router.
///
/// Oturum yoksa giriş akışı, varsa sekmeler gösterilir. Giriş, kayıt, çıkış ve hesap
/// silme ekranları bir yere geçiş yapmaz; yalnızca oturumu değiştirir, geçişi bu sınıf yapar.
/// Sekmeler her oturumda yeniden kurulur: önceki hesabın verisi ekranlarda kalmaz.
final class AppRouter {

    // MARK: - Properties

    private let window: UIWindow
    private let dependencies: AppDependencies
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Init

    init(window: UIWindow, dependencies: AppDependencies) {
        self.window = window
        self.dependencies = dependencies
    }

    // MARK: - Start

    func start() {
        let authService = dependencies.authService

        authService.accountChanges
            .map { $0?.id }
            .removeDuplicates()
            .sink { [weak self] accountId in
                guard let self else { return }
                self.showRoot(isSignedIn: accountId != nil)
            }
            .store(in: &cancellables)

        // Apple ile giriş izni Ayarlar'dan geri alındıysa uygulama öne gelince oturum kapanır.
        NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)
            .sink { _ in
                Task { await authService.verifyAppleSession() }
            }
            .store(in: &cancellables)

        window.makeKeyAndVisible()
        Task { await authService.verifyAppleSession() }
    }

    // MARK: - Root

    private func showRoot(isSignedIn: Bool) {
        let root: UIViewController = isSignedIn
            ? MainTabBarController(dependencies: dependencies)
            : NestoNavigationController(rootViewController: LoginRouter.createModule(dependencies: dependencies))

        guard window.rootViewController != nil else {
            window.rootViewController = root
            return
        }
        UIView.transition(with: window, duration: 0.35, options: .transitionCrossDissolve) {
            self.window.rootViewController = root
        }
    }
}
