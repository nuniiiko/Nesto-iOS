//
//  ReminderScheduler.swift
//  Nesto
//

import Foundation
import UserNotifications

// MARK: - ReminderAuthorization

enum ReminderAuthorization {
    case notDetermined
    case allowed
    case denied
}

// MARK: - ReminderSchedulerProtocol

/// Rezervasyon hatırlatıcılarını kuran servis.
protocol ReminderSchedulerProtocol: AnyObject {
    func authorization() async -> ReminderAuthorization
    /// İzin daha önce sorulmadıysa sorar. İzin varsa `true`.
    func requestAuthorizationIfNeeded() async -> Bool
    /// İzin varsa hatırlatıcıları kurar; kurulduysa `true`.
    @discardableResult
    func scheduleReminders(for details: ReservationDetails, now: Date) async -> Bool
    /// İptal, saat değişikliği ve girişten sonra bekleyen hatırlatıcıları kaldırır.
    func cancelReminders(for reservationId: String)
}

// MARK: - NotificationReminderScheduler

/// Yerel bildirimlerle iki hatırlatıcı kurar:
/// 1. Başlangıçtan 30 dk önce: masan hazırlanıyor.
/// 2. Başlangıçtan 10 dk sonra: hâlâ giriş yapılmadıysa, kalan süreyi hatırlatır.
final class NotificationReminderScheduler: ReminderSchedulerProtocol {

    // MARK: - Properties

    private let center: UNUserNotificationCenter

    // MARK: - Init

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    // MARK: - Authorization

    func authorization() async -> ReminderAuthorization {
        switch await center.notificationSettings().authorizationStatus {
        case .notDetermined: return .notDetermined
        case .denied: return .denied
        default: return .allowed
        }
    }

    func requestAuthorizationIfNeeded() async -> Bool {
        switch await authorization() {
        case .allowed: return true
        case .denied: return false
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        }
    }

    // MARK: - Scheduling

    @discardableResult
    func scheduleReminders(for details: ReservationDetails, now: Date) async -> Bool {
        guard await authorization() == .allowed else { return false }
        cancelReminders(for: details.id)

        let start = details.reservation.startsAt
        let texts = details.timeTexts(now: now)
        let place = "\(details.venueName), masa \(details.tableNumber)"

        let reminders = [
            (Self.arrivalId(details.id), start.addingTimeInterval(-30 * 60),
             "Masan 30 dakika sonra hazır", "\(place) · \(texts.hours). Girişte QR kodu okutmayı unutma."),
            (Self.checkInId(details.id), start.addingTimeInterval(10 * 60),
             "Girişini yapmadın", "\(place). 20 dakika içinde QR ile giriş yapmazsan masa başkalarına açılır.")
        ]

        var didSchedule = false
        for (id, date, title, body) in reminders where date > now {
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: date.timeIntervalSince(now), repeats: false)
            if (try? await center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))) != nil {
                didSchedule = true
            }
        }
        return didSchedule
    }

    func cancelReminders(for reservationId: String) {
        center.removePendingNotificationRequests(withIdentifiers: [Self.arrivalId(reservationId), Self.checkInId(reservationId)])
    }

    // MARK: - Identifiers

    private static func arrivalId(_ reservationId: String) -> String { "\(reservationId).arrival" }
    private static func checkInId(_ reservationId: String) -> String { "\(reservationId).checkin" }
}
