import Testing
@testable import PackingBuddyCore

@Suite("validateImportPayload")
struct ImportValidationTests {
    @Test func acceptsMinimalPayloadAndReturnsTrip() {
        let payload = makeValidPayload()
        let result = captureError { _ = try validateImportPayload(.object(payload)) }
        #expect(result == nil)
        let trip = try? validateImportPayload(.object(payload))
        #expect(trip == payload["trip"])
    }

    @Test func acceptsGarmentsAssignedToDays() {
        let socks = jsonSocks()
        let payload = makeValidPayload(
            garments: [socks],
            dayOverrides: ["2025-06-01": jsonDay(["wornGarmentIds": .array([socks["id"]!])])]
        )
        #expect(captureError { try validateImportPayload(.object(payload)) } == nil)
    }

    @Test func throwsForNullPayload() {
        #expect(expectThrows("Invalid JSON payload") { try validateImportPayload(.null) })
    }

    @Test func throwsForNonObjectPayload() {
        #expect(expectThrows("Invalid JSON payload") { try validateImportPayload("string") })
    }

    @Test func throwsWhenSchemaVersionMissing() {
        var payload = makeValidPayload()
        payload["schemaVersion"] = nil
        #expect(expectThrows("schemaVersion") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenSchemaVersionNotOne() {
        var payload = makeValidPayload()
        payload["schemaVersion"] = 2
        #expect(expectThrows("schemaVersion") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenTripMissing() {
        #expect(expectThrows("trip object") { try validateImportPayload(["schemaVersion": 1]) })
    }

    @Test func throwsForInvalidStartDate() {
        var payload = makeValidPayload()
        setTripField(&payload, "startDate", "not-a-date")
        #expect(expectThrows("startDate") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsForInvalidEndDate() {
        var payload = makeValidPayload()
        setTripField(&payload, "endDate", "2025-13-01")
        #expect(expectThrows("endDate") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenStartAfterEnd() {
        var payload = makeValidPayload()
        setTripField(&payload, "startDate", "2025-06-05")
        setTripField(&payload, "endDate", "2025-06-01")
        #expect(expectThrows("startDate cannot be after") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenSpanExceedsMaximum() {
        var payload = makeValidPayload()
        setTripField(&payload, "startDate", "2020-01-01")
        setTripField(&payload, "endDate", "2099-12-31")
        #expect(expectThrows("exceeds the maximum") { try validateImportPayload(.object(payload)) })
    }

    @Test func rejectsSpanOneDayOverCap() {
        var payload = makeValidPayload()
        setTripField(&payload, "startDate", "2025-01-01")
        setTripField(&payload, "endDate", "2026-01-02")
        #expect(expectThrows("exceeds the maximum") { try validateImportPayload(.object(payload)) })
    }

    @Test func acceptsSpanAtExactlyTheCap() {
        var payload = makeValidPayload()
        setTripField(&payload, "startDate", "2024-01-01")
        setTripField(&payload, "endDate", "2024-12-31")
        var days: [String: JSONValue] = [:]
        for date in enumerateDates("2024-01-01", "2024-12-31") { days[date] = jsonDay() }
        setTripField(&payload, "days", .object(days))
        #expect(captureError { try validateImportPayload(.object(payload)) } == nil)
    }

    @Test func throwsWhenGarmentsNotArray() {
        var payload = makeValidPayload()
        setTripField(&payload, "garments", "not an array")
        #expect(expectThrows("garments must be an array") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenGarmentMissingId() {
        let garment: JSONValue = ["type": "Shoes", "color": "Black", "noWashRequired": true]
        let payload = makeValidPayload(garments: [garment])
        #expect(expectThrows("valid string id") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenGarmentHasEmptyId() {
        let garment: JSONValue = ["id": "  ", "type": "Shoes", "color": "Black", "noWashRequired": true]
        let payload = makeValidPayload(garments: [garment])
        #expect(expectThrows("valid string id") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenGarmentHasInvalidType() {
        let garment: JSONValue = ["id": "g1", "type": "Swimsuit", "color": "Black", "noWashRequired": true]
        let payload = makeValidPayload(garments: [garment])
        #expect(expectThrows("invalid type") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenDaysObjectMissing() {
        var payload = makeValidPayload()
        var trip = payload["trip"]!.objectValue!
        trip["days"] = nil
        payload["trip"] = .object(trip)
        #expect(expectThrows("days object") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenDayEntryMissing() {
        var payload = makeValidPayload()
        removeDay(&payload, date: "2025-06-01")
        #expect(expectThrows("Missing day entry") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenWornGarmentIdsNotArray() {
        var payload = makeValidPayload()
        setDayField(&payload, date: "2025-06-01", "wornGarmentIds", "not-array")
        #expect(expectThrows("wornGarmentIds array") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenDayReferencesUnknownGarment() {
        var payload = makeValidPayload()
        setDayField(&payload, date: "2025-06-01", "wornGarmentIds", .array(["nonexistent"]))
        #expect(expectThrows("unknown garment ID") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenDayAssignsTwoOfSameType() {
        let payload = makeValidPayload(
            garments: [jsonSocks("s1"), jsonSocks("s2")],
            dayOverrides: ["2025-06-01": jsonDay(["wornGarmentIds": .array(["s1", "s2"])])]
        )
        #expect(expectThrows("more than one garment for Socks") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenEveningWornNotArray() {
        var payload = makeValidPayload()
        setDayField(&payload, date: "2025-06-01", "eveningWornGarmentIds", "bad")
        #expect(expectThrows("eveningWornGarmentIds must be an array") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenEveningReferencesUnknown() {
        var payload = makeValidPayload()
        setDayField(&payload, date: "2025-06-01", "eveningWornGarmentIds", .array(["unknown-id"]))
        #expect(expectThrows("evening attire references unknown") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenEveningGarmentWrongType() {
        let payload = makeValidPayload(
            garments: [jsonSocks("s1")],
            dayOverrides: ["2025-06-01": jsonDay(["eveningWornGarmentIds": .array(["s1"]), "eveningAttire": true])]
        )
        #expect(expectThrows("evening attire must be tops/bottoms") { try validateImportPayload(.object(payload)) })
    }

    @Test func acceptsDressShirtInEvening() {
        let payload = makeValidPayload(
            garments: [jsonDressShirt("ds1")],
            dayOverrides: ["2025-06-01": jsonDay(["eveningWornGarmentIds": .array(["ds1"]), "eveningAttire": true])]
        )
        #expect(captureError { try validateImportPayload(.object(payload)) } == nil)
    }

    @Test func throwsWhenAccessoryGarmentWrongType() {
        let payload = makeValidPayload(
            garments: [jsonSocks("s1")],
            dayOverrides: ["2025-06-01": jsonDay(["accessoryWornGarmentIds": .array(["s1"]), "accessories": true])]
        )
        #expect(expectThrows("accessories must be Jacket or Hats") { try validateImportPayload(.object(payload)) })
    }

    @Test func acceptsJacketInAccessories() {
        let payload = makeValidPayload(
            garments: [jsonJacket("j1")],
            dayOverrides: ["2025-06-01": jsonDay(["accessoryWornGarmentIds": .array(["j1"]), "accessories": true])]
        )
        #expect(captureError { try validateImportPayload(.object(payload)) } == nil)
    }

    @Test func throwsWhenEveningAttireNotBoolean() {
        var payload = makeValidPayload()
        setDayField(&payload, date: "2025-06-01", "eveningAttire", "yes")
        #expect(expectThrows("eveningAttire must be a boolean") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenLaundryDayNotBoolean() {
        var payload = makeValidPayload()
        setDayField(&payload, date: "2025-06-01", "laundryDay", 1)
        #expect(expectThrows("laundryDay as a boolean") { try validateImportPayload(.object(payload)) })
    }

    @Test func throwsWhenLocationActivityNotString() {
        var payload = makeValidPayload()
        setDayField(&payload, date: "2025-06-01", "locationActivity", 42)
        #expect(expectThrows("locationActivity must be a string") { try validateImportPayload(.object(payload)) })
    }

    @Test func acceptsStringLocationActivity() {
        var payload = makeValidPayload()
        setDayField(&payload, date: "2025-06-01", "locationActivity", "Beach day")
        #expect(captureError { try validateImportPayload(.object(payload)) } == nil)
    }
}
