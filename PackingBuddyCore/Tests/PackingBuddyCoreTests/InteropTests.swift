import Foundation
import Testing
@testable import PackingBuddyCore

@Suite("JSONValue encoding")
struct JSONValueEncodingTests {
    @Test func wholeNumbersEncodeAsIntegers() throws {
        let value: JSONValue = ["wearDaysBeforeDirty": .number(2)]
        let json = String(data: try value.prettyData(), encoding: .utf8) ?? ""
        #expect(json.contains("\"wearDaysBeforeDirty\" : 2"))
        #expect(!json.contains("2.0"))
    }

    @Test func roundTripsThroughData() throws {
        let original: JSONValue = [
            "schemaVersion": 1,
            "nested": ["a": .array([1, 2, 3]), "b": .null, "flag": true]
        ]
        let data = try original.prettyData()
        let decoded = try JSONValue(data: data)
        #expect(decoded == original)
    }
}

@Suite("Trip export shape")
struct ExportShapeTests {
    private func sampleTrip() -> Trip {
        Trip(
            id: "trip-1", name: "Paris", startDate: "2025-06-01", endDate: "2025-06-02",
            garments: [
                Garment(id: "sh1", type: .shoes, color: .brown, noWashRequired: true, wearDaysBeforeDirty: nil),
                Garment(id: "s1", type: .socks, color: .white, noWashRequired: false, wearDaysBeforeDirty: 2)
            ],
            days: [
                "2025-06-01": Day(wornGarmentIds: ["sh1", "s1"], locationActivity: "Louvre"),
                "2025-06-02": Day()
            ]
        )
    }

    @Test func entireTripPayloadHasEnvelope() {
        let payload = sampleTrip().entireTripExportPayload()
        #expect(payload["schemaVersion"]?.numberValue == 1)
        #expect(payload["exportType"]?.stringValue == "entire-trip")
        #expect(payload["trip"]?["name"]?.stringValue == "Paris")
    }

    @Test func noWashGarmentSerializesWearDaysAsNull() {
        let garmentJSON = sampleTrip().garments[0].toJSON()
        #expect(garmentJSON["wearDaysBeforeDirty"]?.isNull == true)
    }

    @Test func suitcasePayloadHasGarmentsOnly() {
        let payload = sampleTrip().suitcaseExportPayload()
        #expect(payload["exportType"]?.stringValue == "suitcase-only")
        #expect(payload["suitcase"]?["garments"]?.arrayValue?.count == 2)
    }

    @Test func filenamesIncludeDates() {
        let trip = sampleTrip()
        #expect(trip.entireTripExportFilename == "packing-buddy-trip-2025-06-01-to-2025-06-02.json")
        #expect(trip.suitcaseExportFilename == "packing-buddy-suitcase-2025-06-01-to-2025-06-02.json")
    }

    /// The exported payload must pass the same validator the web app applies on
    /// import — the strongest guarantee that an iOS export loads in the web app.
    @Test func exportedTripPassesImportValidation() {
        let payload = sampleTrip().entireTripExportPayload()
        #expect(captureError { try validateImportPayload(payload) } == nil)
    }
}

@Suite("parseImportPayload")
struct ParseImportTests {
    @Test func parsesEntireTrip() throws {
        let payload = makeValidPayload(garments: [jsonSocks("s1")],
            dayOverrides: ["2025-06-01": jsonDay(["wornGarmentIds": .array(["s1"])])])
        let result = try parseImportPayload(.object(payload))
        guard case .trip(let trip) = result else { Issue.record("expected trip"); return }
        #expect(trip.garments.count == 1)
        #expect(trip.days["2025-06-01"]?.wornGarmentIds == ["s1"])
    }

    @Test func parsesSuitcaseOnly() throws {
        let payload: JSONValue = [
            "schemaVersion": 1,
            "exportType": "suitcase-only",
            "suitcase": ["garments": .array([jsonSocks("s1", wearDays: 3), jsonShoes("sh1")])]
        ]
        let result = try parseImportPayload(payload)
        guard case .suitcase(let garments) = result else { Issue.record("expected suitcase"); return }
        #expect(garments.count == 2)
        #expect(garments[0].wearDaysBeforeDirty == 3)
        #expect(garments[1].noWashRequired == true)
        #expect(garments[1].wearDaysBeforeDirty == nil)
    }

    @Test func throwsWhenNeitherTripNorSuitcase() {
        let payload: JSONValue = ["schemaVersion": 1]
        #expect(expectThrows("either trip or suitcase") { try parseImportPayload(payload) })
    }

    @Test func throwsForBadSchemaVersion() {
        let payload: JSONValue = ["schemaVersion": 2, "suitcase": ["garments": .array([])]]
        #expect(expectThrows("schemaVersion") { try parseImportPayload(payload) })
    }

    @Test func suitcaseDefaultsMissingId() throws {
        let garment: JSONValue = ["type": "Shoes", "color": "Black", "noWashRequired": true]
        let payload: JSONValue = ["schemaVersion": 1, "suitcase": ["garments": .array([garment])]]
        let result = try parseImportPayload(payload)
        guard case .suitcase(let garments) = result else { Issue.record("expected suitcase"); return }
        #expect(!garments[0].id.isEmpty)
    }

    @Test func suitcaseRejectsInvalidGarment() {
        let garment: JSONValue = ["id": "g1", "type": "Swimsuit", "color": "Black", "noWashRequired": true]
        let payload: JSONValue = ["schemaVersion": 1, "suitcase": ["garments": .array([garment])]]
        #expect(expectThrows("invalid type") { try parseImportPayload(payload) })
    }
}

@Suite("Full round-trip")
struct RoundTripTests {
    /// Export a trip to JSON bytes, decode, parse, and confirm the trip survives
    /// intact — the end-to-end interop guarantee.
    @Test func tripSurvivesExportThenImport() throws {
        let original = Trip(
            id: "trip-1", name: "Round Trip", startDate: "2025-07-01", endDate: "2025-07-03",
            garments: [
                Garment(id: "sh1", type: .shoes, color: .black, noWashRequired: true, wearDaysBeforeDirty: nil),
                Garment(id: "p1", type: .pants, color: .navy, noWashRequired: false, wearDaysBeforeDirty: 3),
                Garment(id: "j1", type: .jacket, color: .olive, noWashRequired: true, wearDaysBeforeDirty: nil)
            ],
            days: [
                "2025-07-01": Day(wornGarmentIds: ["sh1", "p1"], laundryDay: false, locationActivity: "Arrive"),
                "2025-07-02": Day(wornGarmentIds: ["p1"], accessoryWornGarmentIds: ["j1"], accessories: true, laundryDay: true),
                "2025-07-03": Day()
            ]
        )

        let data = try original.entireTripExportPayload().prettyData()
        let decoded = try JSONValue(data: data)
        let result = try parseImportPayload(decoded)

        guard case .trip(let restored) = result else { Issue.record("expected trip"); return }
        #expect(restored.id == original.id)
        #expect(restored.name == original.name)
        #expect(restored.startDate == original.startDate)
        #expect(restored.endDate == original.endDate)
        #expect(restored.garments == original.garments)
        #expect(restored.days == original.days)
        #expect(restored == original)
    }
}
