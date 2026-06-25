import Testing
@testable import PackingBuddyCore

@Suite("isISODate")
struct ISODateTests {
    @Test func acceptsValidDate() { #expect(isISODate("2025-06-15")) }
    @Test func acceptsLeapFeb29() { #expect(isISODate("2024-02-29")) }
    @Test func rejectsFeb29NonLeap() { #expect(!isISODate("2025-02-29")) }
    @Test func rejectsMonth13() { #expect(!isISODate("2025-13-01")) }
    @Test func rejectsDay00() { #expect(!isISODate("2025-01-00")) }
    @Test func rejectsNonPaddedMonth() { #expect(!isISODate("2025-1-01")) }
    @Test func rejectsNonPaddedDay() { #expect(!isISODate("2025-01-1")) }
    @Test func rejectsArbitraryString() { #expect(!isISODate("not-a-date")) }
    @Test func rejectsEmptyString() { #expect(!isISODate("")) }
}

@Suite("parse / format ISO date")
struct ParseFormatTests {
    @Test func parsesValidString() {
        let date = parseISODate("2025-06-15")
        #expect(date.year == 2025)
        #expect(date.month == 6)
        #expect(date.day == 15)
    }

    @Test func formatsDate() {
        #expect(formatISODate(CivilDate(year: 2025, month: 1, day: 5)) == "2025-01-05")
    }

    @Test func roundtrips() {
        let iso = "2024-12-31"
        #expect(formatISODate(parseISODate(iso)) == iso)
    }
}

@Suite("enumerateDates")
struct EnumerateDatesTests {
    @Test func singleDay() {
        #expect(enumerateDates("2025-01-01", "2025-01-01") == ["2025-01-01"])
    }

    @Test func threeDaySpan() {
        #expect(enumerateDates("2025-01-01", "2025-01-03") == ["2025-01-01", "2025-01-02", "2025-01-03"])
    }

    @Test func monthBoundary() {
        #expect(enumerateDates("2025-01-30", "2025-02-02") ==
            ["2025-01-30", "2025-01-31", "2025-02-01", "2025-02-02"])
    }

    @Test func nonLeapFebToMarch() {
        #expect(enumerateDates("2025-02-28", "2025-03-01") == ["2025-02-28", "2025-03-01"])
    }

    @Test func leapYearIncludesFeb29() {
        #expect(enumerateDates("2024-02-28", "2024-03-01") == ["2024-02-28", "2024-02-29", "2024-03-01"])
    }
}

@Suite("countTripDays / trip-length cap")
struct CountTripDaysTests {
    @Test func singleDayInclusive() { #expect(countTripDays("2025-01-01", "2025-01-01") == 1) }
    @Test func spanInclusive() { #expect(countTripDays("2025-01-01", "2025-01-03") == 3) }

    @Test func acrossDSTSpringForward() {
        #expect(countTripDays("2025-03-08", "2025-03-10") == 3)
    }

    @Test func agreesWithEnumerateForLongSpan() {
        #expect(countTripDays("2020-01-01", "2099-12-31") ==
            enumerateDates("2020-01-01", "2099-12-31").count)
    }

    @Test func acceptsSpanAtExactlyTheCap() {
        #expect(countTripDays("2024-01-01", "2024-12-31") == 366)
        #expect(!(countTripDays("2024-01-01", "2024-12-31") > maxTripDays))
    }

    @Test func rejectsSpanOneDayOverCap() {
        #expect(countTripDays("2025-01-01", "2026-01-01") == 366)
        #expect(countTripDays("2025-01-01", "2026-01-02") > maxTripDays)
    }

    @Test func rejectsMultiDecadeSpan() {
        #expect(countTripDays("2020-01-01", "2099-12-31") > maxTripDays)
    }
}
