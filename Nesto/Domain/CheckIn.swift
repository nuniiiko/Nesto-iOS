//
//  CheckIn.swift
//  Nesto
//

import Foundation

// MARK: - CheckInFailure

/// QR ile girişin reddedilme nedenleri. Her biri kullanıcıya ayrı bir açıklama gösterir.
enum CheckInFailure: Error, Equatable {
    case invalidCode
    case noReservation
    case wrongVenue(expected: String)
    case tooEarly(minutes: Int)
    case expired
    case alreadyCheckedIn

    var title: String {
        switch self {
        case .invalidCode: return "Bu bir Nesto kodu değil"
        case .noReservation: return "Bu mekânda rezervasyonun yok"
        case .wrongVenue: return "Yanlış mekân"
        case .tooEarly: return "Biraz erkencisin"
        case .expired: return "Giriş süresi doldu"
        case .alreadyCheckedIn: return "Girişin zaten yapılmış"
        }
    }

    var message: String {
        switch self {
        case .invalidCode:
            return "Mekân girişindeki Nesto kodunu okut ya da altındaki kısa kodu yaz."
        case .noReservation:
            return "Önce bir masa ayır; giriş, rezervasyon saatinden 15 dakika önce açılır."
        case .wrongVenue(let expected):
            return "Bugünkü rezervasyonun \(expected) için. O mekânın kodunu okutmalısın."
        case .tooEarly(let minutes):
            return "Giriş \(TimeText.waitingTime(minutes)) sonra açılacak. Masan hazır olduğunda tekrar dene."
        case .expired:
            return "30 dakikalık varış süresi geçti; masa başkalarına açıldı."
        case .alreadyCheckedIn:
            return "Masan seni bekliyor. İyi çalışmalar!"
        }
    }
}

// MARK: - VenueCheckInCode

/// Mekân girişindeki QR kodunun içeriği: `nesto://checkin/<mekân kimliği>`.
enum VenueCheckInCode {

    static let scheme = "nesto"
    static let host = "checkin"

    static func payload(for venue: Venue) -> String {
        "\(scheme)://\(host)/\(venue.id)"
    }

    /// Okunan QR içeriğinden ya da elle yazılan kısa koddan mekânı bulur.
    static func venue(from code: String, in venues: [Venue]) -> Venue? {
        let trimmed = code.trimmingCharacters(in: .whitespacesAndNewlines)
        if let url = URL(string: trimmed), url.scheme == scheme, url.host == host {
            let venueId = url.lastPathComponent
            return venues.first { $0.id == venueId }
        }
        return venues.first { $0.checkInCode.caseInsensitiveCompare(trimmed) == .orderedSame }
    }
}

// MARK: - CheckInValidator

/// Okunan kodun hangi rezervasyon için geçerli olduğuna karar verir.
///
/// Statik bir mekân kodu tek başına girişi onaylamaz: kullanıcının o mekânda,
/// giriş penceresi içinde onaylı bir rezervasyonu olmalıdır.
enum CheckInValidator {

    static func validate(
        code: String,
        reservations: [ReservationDetails],
        venues: [Venue],
        now: Date
    ) -> Result<ReservationDetails, CheckInFailure> {
        guard let venue = VenueCheckInCode.venue(from: code, in: venues) else {
            return .failure(.invalidCode)
        }

        let upcoming = reservations
            .filter { $0.status.blocksTable && $0.reservation.endsAt > now }
            .sorted { $0.reservation.startsAt < $1.reservation.startsAt }
        let atVenue = upcoming.filter { $0.reservation.venueId == venue.id }

        if atVenue.contains(where: { $0.status == .checkedIn }) {
            return .failure(.alreadyCheckedIn)
        }
        guard let next = atVenue.first(where: { $0.status == .confirmed }) else {
            // Başka bir mekânda aynı gün başlayan rezervasyon varsa kullanıcı yanlış kapıdadır.
            if let elsewhere = upcoming.first(where: { $0.status == .confirmed && Calendar.current.isDate($0.reservation.startsAt, inSameDayAs: now) }) {
                return .failure(.wrongVenue(expected: elsewhere.venueName))
            }
            return .failure(.noReservation)
        }

        let opensAt = next.reservation.startsAt.addingTimeInterval(-ReservationRules.earlyCheckIn)
        if now < opensAt {
            return .failure(.tooEarly(minutes: Int(ceil(opensAt.timeIntervalSince(now) / 60))))
        }
        if now > next.reservation.startsAt.addingTimeInterval(ReservationRules.arrivalTolerance) {
            return .failure(.expired)
        }
        return .success(next)
    }
}
