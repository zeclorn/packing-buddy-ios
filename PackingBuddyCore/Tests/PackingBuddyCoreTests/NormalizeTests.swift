import Testing
@testable import PackingBuddyCore

@Suite("normalizeTrip")
struct NormalizeTripTests {
    /// Mirrors the `rawBase` fixture from logic.test.js.
    private func rawBase(
        id: JSONValue? = "trip-1",
        name: JSONValue? = "Summer Trip",
        garments: [JSONValue] = [],
        days: [String: JSONValue]? = nil
    ) -> JSONValue {
        var obj: [String: JSONValue] = [
            "startDate": "2025-07-01",
            "endDate": "2025-07-02",
            "garments": .array(garments),
            "days": .object(days ?? ["2025-07-01": jsonDay(), "2025-07-02": jsonDay()])
        ]
        if let id { obj["id"] = id }
        if let name { obj["name"] = name }
        return .object(obj)
    }

    @Test func preservesCoreFields() {
        let trip = normalizeTrip(rawBase())
        #expect(trip.id == "trip-1")
        #expect(trip.name == "Summer Trip")
        #expect(trip.startDate == "2025-07-01")
        #expect(trip.endDate == "2025-07-02")
    }

    @Test func generatesIdWhenMissing() {
        let trip = normalizeTrip(rawBase(id: nil))
        #expect(!trip.id.isEmpty)
    }

    @Test func defaultsNameToEmpty() {
        let trip = normalizeTrip(rawBase(name: nil))
        #expect(trip.name == "")
    }

    @Test func forcesNoWashForShoes() {
        let raw = rawBase(garments: [["id": "g1", "type": "Shoes", "color": "Black", "noWashRequired": false]])
        let trip = normalizeTrip(raw)
        #expect(trip.garments[0].noWashRequired == true)
        #expect(trip.garments[0].wearDaysBeforeDirty == nil)
    }

    @Test func forcesNoWashForCustom() {
        let raw = rawBase(garments: [["id": "g1", "type": "Custom", "color": "Black", "noWashRequired": false, "customName": "Badge"]])
        let trip = normalizeTrip(raw)
        #expect(trip.garments[0].noWashRequired == true)
    }

    @Test func wearDaysNilForNoWashGarments() {
        let raw = rawBase(garments: [["id": "g1", "type": "Socks", "color": "White", "noWashRequired": true]])
        let trip = normalizeTrip(raw)
        #expect(trip.garments[0].wearDaysBeforeDirty == nil)
    }

    @Test func migratesJacketToAccessorySlot() {
        let raw = rawBase(
            garments: [jsonJacket("j1")],
            days: ["2025-07-01": jsonDay(["wornGarmentIds": .array(["j1"])]), "2025-07-02": jsonDay()]
        )
        let day = normalizeTrip(raw).days["2025-07-01"]
        #expect(day?.wornGarmentIds.contains("j1") == false)
        #expect(day?.accessoryWornGarmentIds.contains("j1") == true)
    }

    @Test func removesCustomFromWorn() {
        let raw = rawBase(
            garments: [["id": "c1", "type": "Custom", "color": "Black", "noWashRequired": true]],
            days: ["2025-07-01": jsonDay(["wornGarmentIds": .array(["c1"])]), "2025-07-02": jsonDay()]
        )
        #expect(normalizeTrip(raw).days["2025-07-01"]?.wornGarmentIds.contains("c1") == false)
    }

    @Test func removesCustomFromEvening() {
        let raw = rawBase(
            garments: [["id": "c1", "type": "Custom", "color": "Black", "noWashRequired": true]],
            days: ["2025-07-01": jsonDay(["eveningWornGarmentIds": .array(["c1"]), "eveningAttire": true]), "2025-07-02": jsonDay()]
        )
        #expect(normalizeTrip(raw).days["2025-07-01"]?.eveningWornGarmentIds.contains("c1") == false)
    }

    @Test func initializesMissingDays() {
        let raw = rawBase(days: [:])
        let trip = normalizeTrip(raw)
        #expect(trip.days["2025-07-01"] != nil)
        #expect(trip.days["2025-07-01"]?.wornGarmentIds == [])
        #expect(trip.days["2025-07-01"]?.laundryDay == false)
    }

    @Test func deduplicatesWornIds() {
        let raw = rawBase(
            garments: [jsonSocks("s1")],
            days: ["2025-07-01": jsonDay(["wornGarmentIds": .array(["s1", "s1"])]), "2025-07-02": jsonDay()]
        )
        #expect(normalizeTrip(raw).days["2025-07-01"]?.wornGarmentIds.filter { $0 == "s1" }.count == 1)
    }

    @Test func setsAccessoriesFlagWhenAccessoryPopulated() {
        let raw = rawBase(
            garments: [jsonJacket("j1")],
            days: ["2025-07-01": jsonDay(["accessoryWornGarmentIds": .array(["j1"]), "accessories": false]), "2025-07-02": jsonDay()]
        )
        #expect(normalizeTrip(raw).days["2025-07-01"]?.accessories == true)
    }
}
