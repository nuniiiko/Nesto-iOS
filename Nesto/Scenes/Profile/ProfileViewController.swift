//
//  ProfileViewController.swift
//  Nesto
//

import Combine
import UIKit

/// Profil ekranının UIKit tarafındaki taşıyıcısı.
///
/// Bildirim izni Ayarlar'dan değiştirilip dönüldüğünde durum tazelensin diye
/// uygulamanın öne gelişi dinlenir.
final class ProfileViewController<ViewModel: ProfileViewModelInterface>: BaseViewController<ProfileView<ViewModel>, ViewModel> {

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)
            .sink { [weak self] _ in
                guard let self, self.viewIfLoaded?.window != nil else { return }
                self.viewModel.viewWillAppear()
            }
            .store(in: &cancellables)
    }
}
