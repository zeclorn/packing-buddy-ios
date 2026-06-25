import Foundation
import PackingBuddyCore

/// App-side date helpers that bridge `Foundation.Date` (for "today" / pickers)
/// and the ISO `yyyy-MM-dd` strings the core engine works in.
enum AppDates {
    /// Today's date as an ISO `yyyy-MM-dd` string, optionally offset by `days`.
    static func todayISO(offsetDays days: Int = 0) -> String {
        let calendar = Calendar.current
        let date = calendar.date(byAdding: .day, value: days, to: Date()) ?? Date()
        let components = calendar.dateComponents([.year, .month, .day], from: date)
        return formatISODate(CivilDate(
            year: components.year ?? 2025,
            month: components.month ?? 1,
            day: components.day ?? 1
        ))
    }

    /// Converts an ISO `yyyy-MM-dd` string into a `Date` (local midnight) for
    /// display formatting and `DatePicker` binding.
    static func date(fromISO iso: String) -> Date {
        let civil = parseISODate(iso)
        var components = DateComponents()
        components.year = civil.year
        components.month = civil.month
        components.day = civil.day
        return Calendar.current.date(from: components) ?? Date()
    }

    /// Converts a `Date` back into an ISO `yyyy-MM-dd` string.
    static func iso(fromDate date: Date) -> String {
        let components = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return formatISODate(CivilDate(
            year: components.year ?? 2025,
            month: components.month ?? 1,
            day: components.day ?? 1
        ))
    }

    private static let mediumFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter
    }()

    /// A user-friendly rendering of an ISO date (e.g. "Jun 24, 2026").
    static func displayString(fromISO iso: String) -> String {
        mediumFormatter.string(from: date(fromISO: iso))
    }

    private static let weekdayFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE"
        return formatter
    }()

    /// The weekday name for an ISO date (e.g. "Wednesday").
    static func weekdayString(fromISO iso: String) -> String {
        weekdayFormatter.string(from: date(fromISO: iso))
    }
}
