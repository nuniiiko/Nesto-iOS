//
//  SceneDelegate.swift
//  Nesto
//

import UIKit

/// Pencereyi kurar ve kök ekranı (sekme denetleyicisi) yerleştirir.
final class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    // MARK: - Properties

    var window: UIWindow?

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
        window.rootViewController = MainTabBarController(dependencies: dependencies)
        window.tintColor = NestoColor.primaryUIColor
        window.makeKeyAndVisible()
        self.window = window
    }
}
