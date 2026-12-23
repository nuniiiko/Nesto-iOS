//
//  BaseRouter.swift
//  Nesto
//

import UIKit

// MARK: - RouterProtocol

/// Ekranlar arası geçişin ortak sözleşmesi.
///
/// `AnyObject` kısıtı yalnızca referans tiplerinin uymasına izin verir; böylece
/// router'ın tuttuğu controller referansı `weak` olabilir ve döngüsel referans oluşmaz.
protocol RouterProtocol: AnyObject {
    var viewController: UIViewController? { get set }
    var dependencies: AppDependencies { get }

    func push(to destination: UIViewController)
    func present(to destination: UIViewController)
    func pop()
    func popToRoot()
    func replaceStack(with destination: UIViewController)
    func dismiss()
}

// MARK: - BaseRouter

/// Tüm router'ların miras aldığı temel sınıf. Navigasyon işlemlerinin gerçek
/// implementasyonunu tek noktada toplar; ekran router'ları yalnızca nereye
/// gidileceğini söyler, nasıl gidileceğini tekrar yazmaz.
class BaseRouter: RouterProtocol {

    // MARK: - Properties

    /// Geçişlerin üzerinden yürütüleceği güncel ekran.
    weak var viewController: UIViewController?

    /// Yeni modüller kurulurken aktarılan bağımlılıklar (repository, servis, client).
    let dependencies: AppDependencies

    // MARK: - Init

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
    }

    // MARK: - Navigation

    /// Verilen ekranı navigation stack'e ekler.
    func push(to destination: UIViewController) {
        viewController?.navigationController?.pushViewController(destination, animated: true)
    }

    /// Verilen ekranı kendi navigation bar'ı olan bir modal olarak açar.
    func present(to destination: UIViewController) {
        let navigationController = NestoNavigationController(rootViewController: destination)
        viewController?.present(navigationController, animated: true)
    }

    /// Navigation stack'te bir önceki ekrana döner.
    func pop() {
        viewController?.navigationController?.popViewController(animated: true)
    }

    /// Navigation stack'in ilk ekranına döner.
    func popToRoot() {
        viewController?.navigationController?.popToRootViewController(animated: true)
    }

    /// Navigation stack'i tek bir ekranla değiştirir; tamamlanan adıma geri dönülemez.
    func replaceStack(with destination: UIViewController) {
        viewController?.navigationController?.setViewControllers([destination], animated: true)
    }

    /// Modal olarak açılmış ekranı kapatır.
    func dismiss() {
        viewController?.dismiss(animated: true)
    }
}

// MARK: - TabRoutable

/// Sekmeler arası geçiş yapabilen router'lar.
///
/// Varsayılan implementasyon protokol uzantısındadır; bir router yalnızca bu
/// protokole uyarak sekme geçişlerini kazanır, kodu tekrar yazmaz.
protocol TabRoutable: RouterProtocol { }

extension TabRoutable {

    /// Ekranın içinde bulunduğu sekme denetleyicisi. Modal ekranlarda sunan ekran üzerinden bulunur.
    private var tabNavigator: TabNavigating? {
        let host = viewController?.presentingViewController ?? viewController
        return (host as? TabNavigating) ?? host?.tabBarController as? TabNavigating
    }

    func showDiscoverTab(features: Set<TableFeature> = []) {
        tabNavigator?.showDiscover(features: features)
    }

    func showReservationsTab() {
        tabNavigator?.showReservations()
    }
}
