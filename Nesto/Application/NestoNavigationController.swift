//
//  NestoNavigationController.swift
//  Nesto
//

import UIKit

/// Uygulamanın navigation controller'ı.
///
/// Durum çubuğu stilini en üstteki ekrana bırakır; böylece koyu sahneyle açılan
/// ana sayfa açık renk saat ve pil simgesi isteyebilir.
final class NestoNavigationController: UINavigationController {

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationBar.prefersLargeTitles = true
        navigationBar.largeTitleTextAttributes = [.font: NestoTypography.largeTitleUIFont]
    }

    // MARK: - Status Bar

    override var childForStatusBarStyle: UIViewController? {
        topViewController
    }
}
