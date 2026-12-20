//
//  CheckInModels.swift
//  Nesto
//

import Foundation

// MARK: - CameraAccess

/// Kamera izninin ekrana yansıyan hali.
enum CameraAccess: Equatable {
    case unknown
    case allowed
    case denied
    /// Simülatörde ya da kamerası olmayan cihazda.
    case unavailable
}

// MARK: - CheckInPhase

enum CheckInPhase: Equatable {
    case scanning
    case validating
    case success(ReservationDetails)
    case failure(CheckInFailure)
}
