//
//  AppDelegate.swift
//  Nesto
//

import UIKit
import UserNotifications

/// Uygulamanın giriş noktası.
///
/// Uygulama UIKit yaşam döngüsüyle açılır çünkü geçişler router'lar üzerinden
/// `UINavigationController` ile yapılır; ekranların içi SwiftUI'dır.
@main
final class AppDelegate: UIResponder, UIApplicationDelegate {

    // MARK: - Properties

    /// Uygulama öndeyken gelen hatırlatıcıların da görünmesini sağlar.
    private let notificationPresenter = NotificationPresenter()

    // MARK: - UIApplicationDelegate

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        FontRegistrar.registerBundledFonts()
        UNUserNotificationCenter.current().delegate = notificationPresenter
        return true
    }

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: "Default", sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

// MARK: - NotificationPresenter

/// Bildirimlerin uygulama açıkken de banner olarak gösterilmesini sağlar.
final class NotificationPresenter: NSObject, UNUserNotificationCenterDelegate {

    /// Sistem bu metodu ana iş parçacığı dışından çağırabilir; bu yüzden `nonisolated`.
    nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }
}
