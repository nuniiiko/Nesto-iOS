//
//  SceneDelegate.swift
//  Nesto
//

import UIKit

/// Pencereyi kurar; kök ekranın seçimini `AppRouter`'a bırakır.
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    // MARK: - Properties

    var window: UIWindow?
    private var appRouter: AppRouter?

    // MARK: - UIWindowSceneDelegate

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        // Composition root: bağımlılık zinciri yalnızca burada kurulur.
        let dependencies = AppDependencies.live()

        let window = UIWindow(windowScene: windowScene)
        window.tintColor = NestoColor.primaryUIColor
        self.window = window

        let appRouter = AppRouter(window: window, dependencies: dependencies)
        self.appRouter = appRouter
        appRouter.start()
    }
}
