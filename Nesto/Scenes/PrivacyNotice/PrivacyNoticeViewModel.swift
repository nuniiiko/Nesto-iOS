//
//  PrivacyNoticeViewModel.swift
//  Nesto
//

import Combine
import Foundation

// MARK: - PrivacyNoticeViewModelInterface

protocol PrivacyNoticeViewModelInterface: BaseViewModelProtocol {
    var title: String { get }
    var summary: String { get }
    var sections: [PrivacyNotice.Section] { get }
    var versionText: String { get }
    /// Kullanıcı daha önce onayladıysa ne zaman onayladığı.
    var acceptedText: String? { get }
    var asksForAcknowledgement: Bool { get }

    func didTapAcknowledge()
    func didTapClose()
}

// MARK: - PrivacyNoticeViewModel

final class PrivacyNoticeViewModel: BaseViewModel<PrivacyNoticeRouter>, PrivacyNoticeViewModelInterface {

    // MARK: - Properties

    let title = PrivacyNotice.title
    let summary = PrivacyNotice.summary
    let sections = PrivacyNotice.sections
    let versionText = "Metin sürümü: \(PrivacyNotice.version)"

    private let onAcknowledge: (() -> Void)?

    var asksForAcknowledgement: Bool { onAcknowledge != nil }

    var acceptedText: String? {
        guard let account = dependencies.authService.currentAccount else { return nil }
        let date = account.privacyNoticeAcceptedAt.formatted(.dateTime.day().month(.wide).year().locale(Locale(identifier: "tr_TR")))
        return "\(date) tarihinde \(account.privacyNoticeVersion) sürümünü onayladın."
    }

    // MARK: - Init

    init(router: PrivacyNoticeRouter, onAcknowledge: (() -> Void)?) {
        self.onAcknowledge = onAcknowledge
        super.init(router: router)
    }

    // MARK: - Actions

    func didTapAcknowledge() {
        onAcknowledge?()
        router.close()
    }

    func didTapClose() {
        router.close()
    }
}
