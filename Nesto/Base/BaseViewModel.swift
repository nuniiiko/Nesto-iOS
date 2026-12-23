//
//  BaseViewModel.swift
//  Nesto
//

import Combine
import UIKit

// MARK: - BaseViewModelProtocol

/// Tüm view model'lerin uyduğu ortak sözleşme.
///
/// `ObservableObject` sayesinde yayınlanan bir değer değiştiğinde SwiftUI ekranı kendini yeniler.
/// Yaşam döngüsü metotları `BaseViewController` tarafından çağrılır.
protocol BaseViewModelProtocol: ObservableObject {
    func setViewController(_ viewController: UIViewController)
    func viewDidLoad()
    func viewWillAppear()
}

// MARK: - BaseViewModel

/// Router'ı generic olarak alan temel view model.
///
/// `R` tipi `RouterProtocol`'e uymak zorundadır; view model somut bir router
/// sınıfına değil, soyutlamaya bağlı kalır. Yükleme, hata ve iptal yönetimi
/// burada tek kez yazılır, ekranlar yalnızca neyi yükleyeceğini söyler.
class BaseViewModel<R: RouterProtocol>: BaseViewModelProtocol {

    // MARK: - Properties

    /// Bağımlılık enjeksiyonuyla dışarıdan verilen router.
    let router: R

    /// Combine aboneliklerinin ömrü view model'in ömrüne bağlanır.
    var cancellables = Set<AnyCancellable>()
    /// `schedule` ile bekletilen tek iş.
    private var scheduledWork: AnyCancellable?

    /// Router üzerinden erişilen bağımlılıklar; her ekranda ayrıca enjekte etmeye gerek kalmaz.
    var dependencies: AppDependencies { router.dependencies }

    /// Veriler örnekse ekranlar bunu açıkça belirtir.
    var usesSampleData: Bool { dependencies.usesSampleData }

    // MARK: - Init

    /// Router dışarıdan verilir; view model onun nasıl oluşturulduğunu bilmez.
    init(router: R) {
        self.router = router
    }

    // MARK: - BaseViewModelProtocol

    /// Aktif ekranı router'a bildirir; geçişler bu referans üzerinden yapılır.
    func setViewController(_ viewController: UIViewController) {
        router.viewController = viewController
    }

    /// Ekran ilk kez yüklendiğinde çağrılır. Alt sınıflar override eder.
    func viewDidLoad() { }

    /// Ekran her göründüğünde çağrılır. Alt sınıflar override eder.
    func viewWillAppear() { }

    // MARK: - Loading

    /// Asenkron bir işi çalıştırır ve sonucunu `ViewState` olarak bildirir.
    ///
    /// - Parameters:
    ///   - showsLoading: `false` verilirse eldeki içerik yenilenirken iskelet gösterilmez.
    ///   - operation: Yüklenecek veri.
    ///   - update: Durum her değiştiğinde çağrılır.
    ///
    /// `final`: alt sınıflar bu metodu değiştirmez. Ayrıca derleyicinin artımlı derlemede
    /// metodu yanlış adla arayıp "Undefined symbols" bağlama hatası vermesini önler.
    @discardableResult
    final func load<Value>(
        showsLoading: Bool = true,
        _ operation: @escaping @MainActor () async throws -> Value,
        update: @escaping @MainActor (ViewState<Value>) -> Void
    ) -> Task<Void, Never> {
        if showsLoading {
            update(.loading)
        }
        return Task {
            do {
                update(.loaded(try await operation()))
            } catch is CancellationError {
                // Ekran kapanınca iptal edilen iş kullanıcıya hata olarak gösterilmez.
            } catch {
                update(.failed(Self.message(for: error)))
            }
        }
    }

    // MARK: - Scheduling

    /// Verilen anda bir kez çalışır; yeni çağrı öncekini iptal eder. `nil` yalnızca iptal eder.
    /// View model yok olunca bekleyen iş de iptal olur.
    final func schedule(at date: Date?, _ action: @escaping @MainActor () -> Void) {
        scheduledWork = nil
        guard let date else { return }
        let task = Task {
            // Sayaç sıfıra indikten hemen sonra çalışsın diye küçük bir pay eklenir.
            try? await Task.sleep(for: .seconds(max(0, date.timeIntervalSinceNow) + 0.1))
            guard !Task.isCancelled else { return }
            action()
        }
        scheduledWork = AnyCancellable { task.cancel() }
    }

    /// Hatanın kullanıcıya gösterilecek metni.
    static func message(for error: Error) -> String {
        (error as? LocalizedError)?.errorDescription ?? "Bilgiler yüklenemedi. Yeniden dene."
    }
}
