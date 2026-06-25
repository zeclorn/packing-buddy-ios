import Foundation
@testable import PackingBuddyCore

// Shared helpers for the ported logic.test.js suite.

/// Captures any error thrown by `body`, or `nil` if it returns normally.
func captureError(_ body: () throws -> Void) -> Error? {
    do {
        try body()
        return nil
    } catch {
        return error
    }
}

/// Asserts `body` throws an `ImportError` whose message contains `substring`.
func expectThrows(_ substring: String, _ body: () throws -> Void) -> Bool {
    guard let error = captureError(body) as? ImportError else { return false }
    return error.message.contains(substring)
}

// MARK: - Typed-model builders (for the engine tests)

func makeDay(
    wornGarmentIds: [String] = [],
    eveningWornGarmentIds: [String] = [],
    accessoryWornGarmentIds: [String] = [],
    eveningAttire: Bool = false,
    accessories: Bool = false,
    laundryDay: Bool = false,
    locationActivity: String = ""
) -> Day {
    Day(
        wornGarmentIds: wornGarmentIds,
        eveningWornGarmentIds: eveningWornGarmentIds,
        accessoryWornGarmentIds: accessoryWornGarmentIds,
        eveningAttire: eveningAttire,
        accessories: accessories,
        laundryDay: laundryDay,
        locationActivity: locationActivity
    )
}

func makeShoesGarment(_ id: String = "g-shoes") -> Garment {
    Garment(id: id, type: .shoes, color: .black, noWashRequired: true, wearDaysBeforeDirty: nil)
}

func makeSocksGarment(_ id: String = "g-socks", wearDays: Int = 1) -> Garment {
    Garment(id: id, type: .socks, color: .white, noWashRequired: false, wearDaysBeforeDirty: wearDays)
}

func makeTypedTrip(
    startDate: String = "2025-06-01",
    endDate: String = "2025-06-03",
    garments: [Garment] = [],
    days: [String: Day] = [:]
) -> Trip {
    var filled: [String: Day] = [:]
    for date in enumerateDates(startDate, endDate) {
        filled[date] = days[date] ?? makeDay()
    }
    return Trip(id: "trip-1", name: "Test Trip", startDate: startDate, endDate: endDate, garments: garments, days: filled)
}

// MARK: - JSON payload builders (for the validate/normalize tests)

/// A raw JSON "day" object with the given overrides applied.
func jsonDay(_ overrides: [String: JSONValue] = [:]) -> JSONValue {
    var day: [String: JSONValue] = [
        "wornGarmentIds": .array([]),
        "eveningWornGarmentIds": .array([]),
        "accessoryWornGarmentIds": .array([]),
        "eveningAttire": .bool(false),
        "accessories": .bool(false),
        "laundryDay": .bool(false)
    ]
    for (key, value) in overrides { day[key] = value }
    return .object(day)
}

func jsonShoes(_ id: String = "g-shoes") -> JSONValue {
    ["id": .string(id), "type": "Shoes", "color": "Black", "noWashRequired": true]
}

func jsonSocks(_ id: String = "g-socks", wearDays: Int = 1) -> JSONValue {
    ["id": .string(id), "type": "Socks", "color": "White", "noWashRequired": false,
     "wearDaysBeforeDirty": .number(Double(wearDays))]
}

func jsonJacket(_ id: String = "g-jacket") -> JSONValue {
    ["id": .string(id), "type": "Jacket", "color": "Navy", "noWashRequired": true]
}

func jsonDressShirt(_ id: String = "g-dressshirt") -> JSONValue {
    ["id": .string(id), "type": "Dress Shirt", "color": "White", "noWashRequired": false,
     "wearDaysBeforeDirty": 1]
}

/// Builds a valid schemaVersion-1 payload spanning 2025-06-01..02 with the given
/// garments and per-day overrides. Used as a base that tests then mutate.
func makeValidPayload(garments: [JSONValue] = [], dayOverrides: [String: JSONValue] = [:]) -> [String: JSONValue] {
    let start = "2025-06-01"
    let end = "2025-06-02"
    var days: [String: JSONValue] = [:]
    for date in enumerateDates(start, end) {
        days[date] = dayOverrides[date] ?? jsonDay()
    }
    return [
        "schemaVersion": 1,
        "trip": .object([
            "startDate": .string(start),
            "endDate": .string(end),
            "garments": .array(garments),
            "days": .object(days)
        ])
    ]
}

/// Convenience to mutate the trip object inside a payload dictionary.
func setTripField(_ payload: inout [String: JSONValue], _ key: String, _ value: JSONValue) {
    guard var trip = payload["trip"]?.objectValue else { return }
    trip[key] = value
    payload["trip"] = .object(trip)
}

/// Convenience to mutate a single day inside a payload dictionary.
func setDayField(_ payload: inout [String: JSONValue], date: String, _ key: String, _ value: JSONValue) {
    guard var trip = payload["trip"]?.objectValue,
          var days = trip["days"]?.objectValue,
          var day = days[date]?.objectValue else { return }
    day[key] = value
    days[date] = .object(day)
    trip["days"] = .object(days)
    payload["trip"] = .object(trip)
}

func removeDay(_ payload: inout [String: JSONValue], date: String) {
    guard var trip = payload["trip"]?.objectValue,
          var days = trip["days"]?.objectValue else { return }
    days[date] = nil
    trip["days"] = .object(days)
    payload["trip"] = .object(trip)
}
