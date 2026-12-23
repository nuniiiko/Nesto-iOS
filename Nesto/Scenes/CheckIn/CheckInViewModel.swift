//
//  CheckInViewModel.swift
//  Nesto
//

import AVFoundation
import Combine
import Foundation

// MARK: - CheckInViewModelInterface

protocol CheckInViewModelInterface: BaseViewModelProtocol {
    var camera: CameraAccess { get }
    var phase: CheckInPhase { get }
    var manualCode: String { get set }
    var now: Date { get }

    func handleScanned(_ code: String)
    func submitManualCode()
    func scanAgain()
    func didTapClose()
    func didTapSettings()
}

// MARK: - CheckInViewModel

final class CheckInViewModel: BaseViewModel<CheckInRouter>, CheckInViewModelInterface {

    // MARK: - Published Properties

    @Published private(set) var camera: CameraAccess = .unknown
    @Published private(set) var phase: CheckInPhase = .scanning
    @Published var manualCode = ""
    @Published private(set) var now = Date()

    // MARK: - Lifecycle

    override func viewDidLoad() {
        prepareCamera()
    }

    // MARK: - Actions

    func handleScanned(_ code: String) {
        // Kamera aynı kodu saniyede onlarca kez okur; yalnızca ilki işlenir.
        guard phase == .scanning else { return }
        validate(code)
    }

    func submitManualCode() {
        let code = manualCode.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !code.isEmpty, phase == .scanning else { return }
        validate(code)
    }

    func scanAgain() {
        manualCode = ""
        phase = .scanning
    }

    func didTapClose() {
        router.close()
    }

    func didTapSettings() {
        router.openSystemSettings()
    }

    // MARK: - Validation

    private func validate(_ code: String) {
        phase = .validating
        now = Date()
        let now = self.now
        let catalog = dependencies.catalog
        let repository = dependencies.reservationRepository
        let scheduler = dependencies.reminderScheduler

        Task { [weak self] in
            do {
                let venues = try await catalog.venues().map(\.venue)
                let reservations = try await repository.reservations(now: now)
                switch CheckInValidator.validate(code: code, reservations: reservations, venues: venues, now: now) {
                case .success(let details):
                    let checkedIn = try await repository.checkIn(details.id, at: now)
                    // Giriş yapıldı; "girişi unuttun" hatırlatması artık gereksiz.
                    scheduler.cancelReminders(for: details.id)
                    self?.didCheckIn(checkedIn)
                case .failure(let failure):
                    self?.phase = .failure(failure)
                }
            } catch {
                self?.phase = .failure(.invalidCode)
            }
        }
    }

    /// Lamba yanar, kısa bir karşılamadan sonra süren oturum açılır.
    private func didCheckIn(_ details: ReservationDetails) {
        phase = .success(details)
        schedule(at: Date().addingTimeInterval(1.5)) { [weak self] in
            self?.router.showDeskSession(reservationId: details.id)
        }
    }

    // MARK: - Camera

    private func prepareCamera() {
        guard AVCaptureDevice.default(for: .video) != nil else {
            camera = .unavailable
            return
        }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized:
            camera = .allowed
        case .notDetermined:
            Task { [weak self] in
                let granted = await AVCaptureDevice.requestAccess(for: .video)
                self?.camera = granted ? .allowed : .denied
            }
        default:
            camera = .denied
        }
    }
}
