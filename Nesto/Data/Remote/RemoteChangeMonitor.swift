//
//  RemoteChangeMonitor.swift
//  Nesto
//

import UIKit

/// Başka telefonlardaki değişiklikleri fark eder.
///
/// Birkaç saniyede bir yalnızca bir sayaç okunur; sayı değiştiyse açık ekranlar kendini tazeler.
/// Uygulama arka plandayken ya da oturum yokken istek gönderilmez.
final class RemoteChangeMonitor {

    // MARK: - Properties

    private let gateway: SupabaseGateway
    private let onChange: () -> Void
    private var lastVersion: (accountId: String, version: Int)?
    private var task: Task<Void, Never>?

    // MARK: - Init

    init(gateway: SupabaseGateway, onChange: @escaping () -> Void) {
        self.gateway = gateway
        self.onChange = onChange
    }

    deinit {
        task?.cancel()
    }

    // MARK: - Monitoring

    func start(every interval: Duration = .seconds(4)) {
        task?.cancel()
        task = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: interval)
                guard UIApplication.shared.applicationState == .active else { continue }
                await self?.check()
            }
        }
    }

    /// Bağlantı yoksa sessizce geçilir; bir sonraki turda yeniden denenir.
    func check() async {
        guard let accountId = gateway.session?.profile.id,
              let version: Int = try? await gateway.call("change_version") else { return }
        let previous = lastVersion
        lastVersion = (accountId, version)
        if let previous, previous.accountId == accountId, previous.version != version {
            onChange()
        }
    }
}
