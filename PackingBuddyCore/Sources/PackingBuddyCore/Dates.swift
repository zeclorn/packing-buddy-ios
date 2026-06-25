import Foundation

// Calendar math ported from logic.js. All dates are proleptic-Gregorian civil
// dates with no timezone component, so trip-day counting is exact (no DST drift).

/// A timezone-free civil date (year / 1-indexed month / day).
public struct CivilDate: Equatable, Sendable {
    public let year: Int
    public let month: Int
    public let day: Int

    public init(year: Int, month: Int, day: Int) {
        self.year = year
        self.month = month
        self.day = day
    }
}

private func isLeapYear(_ year: Int) -> Bool {
    (year % 4 == 0 && year % 100 != 0) || year % 400 == 0
}

private func daysInMonth(year: Int, month: Int) -> Int {
    switch month {
    case 1, 3, 5, 7, 8, 10, 12: return 31
    case 4, 6, 9, 11: return 30
    case 2: return isLeapYear(year) ? 29 : 28
    default: return 0
    }
}

// Howard Hinnant's days_from_civil / civil_from_days: convert between a civil
// date and a serial day number, enabling exact day arithmetic.
private func daysFromCivil(_ y0: Int, _ m: Int, _ d: Int) -> Int {
    let y = m <= 2 ? y0 - 1 : y0
    let era = (y >= 0 ? y : y - 399) / 400
    let yoe = y - era * 400
    let doy = (153 * (m > 2 ? m - 3 : m + 9) + 2) / 5 + d - 1
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
    return era * 146097 + doe - 719468
}

private func civilFromDays(_ z0: Int) -> (Int, Int, Int) {
    let z = z0 + 719468
    let era = (z >= 0 ? z : z - 146096) / 146097
    let doe = z - era * 146097
    let yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
    let y = yoe + era * 400
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
    let mp = (5 * doy + 2) / 153
    let d = doy - (153 * mp + 2) / 5 + 1
    let m = mp + (mp < 10 ? 3 : -9)
    return (y + (m <= 2 ? 1 : 0), m, d)
}

private func serial(ofISO iso: String) -> Int {
    let date = parseISODate(iso)
    return daysFromCivil(date.year, date.month, date.day)
}

private func iso(fromSerial s: Int) -> String {
    let (y, m, d) = civilFromDays(s)
    return String(format: "%04d-%02d-%02d", y, m, d)
}

/// True iff `value` is a valid `yyyy-MM-dd` calendar date (rejects bad months,
/// out-of-range days, Feb 29 on non-leap years, and non-zero-padded fields).
public func isISODate(_ value: String) -> Bool {
    guard value.range(of: "^[0-9]{4}-[0-9]{2}-[0-9]{2}$", options: .regularExpression) != nil else {
        return false
    }
    let parts = value.split(separator: "-").compactMap { Int($0) }
    guard parts.count == 3 else { return false }
    let (y, m, d) = (parts[0], parts[1], parts[2])
    guard (1...12).contains(m) else { return false }
    guard d >= 1, d <= daysInMonth(year: y, month: m) else { return false }
    return true
}

/// Parses a `yyyy-MM-dd` string into a `CivilDate`. Assumes a well-formed input
/// (callers gate on `isISODate` first); malformed input yields a sentinel date.
public func parseISODate(_ value: String) -> CivilDate {
    let parts = value.split(separator: "-")
    guard parts.count == 3, let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]) else {
        return CivilDate(year: 0, month: 1, day: 1)
    }
    return CivilDate(year: y, month: m, day: d)
}

/// Formats a `CivilDate` back into a zero-padded `yyyy-MM-dd` string.
public func formatISODate(_ date: CivilDate) -> String {
    String(format: "%04d-%02d-%02d", date.year, date.month, date.day)
}

/// Inclusive count of calendar days between two ISO dates, computed arithmetically
/// so a length cap can be enforced without enumerating every day.
public func countTripDays(_ startISO: String, _ endISO: String) -> Int {
    serial(ofISO: endISO) - serial(ofISO: startISO) + 1
}

/// Every ISO date from `startISO` to `endISO` inclusive, in ascending order.
public func enumerateDates(_ startISO: String, _ endISO: String) -> [String] {
    let start = serial(ofISO: startISO)
    let end = serial(ofISO: endISO)
    guard start <= end else { return [] }
    return (start...end).map { iso(fromSerial: $0) }
}

/// Generates a fresh unique identifier (UUID string), matching `makeId`.
public func makeID() -> String {
    UUID().uuidString
}
