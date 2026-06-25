import Testing
@testable import PackingBuddyCore

@Suite("getCombinedWornGarmentIds")
struct CombinedWornTests {
    @Test func emptyForNil() { #expect(getCombinedWornGarmentIds(nil) == []) }

    @Test func onlyWornWhenNoEveningOrAccessories() {
        #expect(getCombinedWornGarmentIds(makeDay(wornGarmentIds: ["a", "b"])) == ["a", "b"])
    }

    @Test func excludesEveningWhenAttireOff() {
        let day = makeDay(wornGarmentIds: ["a"], eveningWornGarmentIds: ["e"], eveningAttire: false)
        #expect(getCombinedWornGarmentIds(day) == ["a"])
    }

    @Test func includesEveningWhenAttireOn() {
        let day = makeDay(wornGarmentIds: ["a"], eveningWornGarmentIds: ["e"], eveningAttire: true)
        #expect(getCombinedWornGarmentIds(day) == ["a", "e"])
    }

    @Test func includesAccessoriesWhenOn() {
        let day = makeDay(wornGarmentIds: ["a"], accessoryWornGarmentIds: ["x"], accessories: true)
        #expect(getCombinedWornGarmentIds(day) == ["a", "x"])
    }

    @Test func deduplicatesAcrossSlots() {
        let day = makeDay(wornGarmentIds: ["a"], eveningWornGarmentIds: ["a", "e"], eveningAttire: true)
        let result = getCombinedWornGarmentIds(day)
        #expect(result.contains("a"))
        #expect(result.contains("e"))
        #expect(result.filter { $0 == "a" }.count == 1)
    }
}

@Suite("computeDayStates")
struct ComputeDayStatesTests {
    @Test func cleanOnFirstDay() {
        let trip = makeTypedTrip(
            startDate: "2025-01-01", endDate: "2025-01-01",
            garments: [makeSocksGarment("s1", wearDays: 2)],
            days: ["2025-01-01": makeDay(wornGarmentIds: ["s1"])]
        )
        #expect(computeDayStates(trip).byDate["2025-01-01"]?.startStatus["s1"] == .clean)
    }

    @Test func incrementsWearAfterWearing() {
        let trip = makeTypedTrip(
            startDate: "2025-01-01", endDate: "2025-01-02",
            garments: [makeSocksGarment("s1", wearDays: 2)],
            days: ["2025-01-01": makeDay(wornGarmentIds: ["s1"])]
        )
        #expect(computeDayStates(trip).byDate["2025-01-02"]?.startWearCount["s1"] == 1)
    }

    @Test func dirtyWhenWearReachesLimit() {
        let trip = makeTypedTrip(
            startDate: "2025-01-01", endDate: "2025-01-02",
            garments: [makeSocksGarment("s1", wearDays: 1)],
            days: ["2025-01-01": makeDay(wornGarmentIds: ["s1"])]
        )
        #expect(computeDayStates(trip).byDate["2025-01-02"]?.startStatus["s1"] == .dirty)
    }

    @Test func laundryResetsUnwornGarments() {
        let trip = makeTypedTrip(
            startDate: "2025-01-01", endDate: "2025-01-03",
            garments: [makeSocksGarment("s1", wearDays: 3)],
            days: [
                "2025-01-01": makeDay(wornGarmentIds: ["s1"]),
                "2025-01-02": makeDay(laundryDay: true),
                "2025-01-03": makeDay()
            ]
        )
        #expect(computeDayStates(trip).byDate["2025-01-03"]?.startWearCount["s1"] == 0)
    }

    @Test func laundryDoesNotResetGarmentWornSameDay() {
        let trip = makeTypedTrip(
            startDate: "2025-01-01", endDate: "2025-01-03",
            garments: [makeSocksGarment("s1", wearDays: 3)],
            days: [
                "2025-01-01": makeDay(wornGarmentIds: ["s1"]),
                "2025-01-02": makeDay(wornGarmentIds: ["s1"], laundryDay: true),
                "2025-01-03": makeDay()
            ]
        )
        #expect(computeDayStates(trip).byDate["2025-01-03"]?.startWearCount["s1"] == 2)
    }

    @Test func noWashGarmentsAlwaysNoWash() {
        let trip = makeTypedTrip(
            startDate: "2025-01-01", endDate: "2025-01-03",
            garments: [makeShoesGarment("shoes-1")],
            days: [
                "2025-01-01": makeDay(wornGarmentIds: ["shoes-1"]),
                "2025-01-02": makeDay(wornGarmentIds: ["shoes-1"]),
                "2025-01-03": makeDay()
            ]
        )
        let byDate = computeDayStates(trip).byDate
        #expect(byDate["2025-01-01"]?.startStatus["shoes-1"] == .noWash)
        #expect(byDate["2025-01-02"]?.startStatus["shoes-1"] == .noWash)
        #expect(byDate["2025-01-03"]?.startStatus["shoes-1"] == .noWash)
    }

    @Test func noWashGarmentsDoNotIncrementWear() {
        let trip = makeTypedTrip(
            startDate: "2025-01-01", endDate: "2025-01-02",
            garments: [makeShoesGarment("shoes-1")],
            days: ["2025-01-01": makeDay(wornGarmentIds: ["shoes-1"])]
        )
        #expect(computeDayStates(trip).byDate["2025-01-02"]?.startWearCount["shoes-1"] == 0)
    }

    @Test func tracksMultipleGarmentsIndependently() {
        let trip = makeTypedTrip(
            startDate: "2025-01-01", endDate: "2025-01-02",
            garments: [makeSocksGarment("s1", wearDays: 1), makeShoesGarment("sh1")],
            days: ["2025-01-01": makeDay(wornGarmentIds: ["s1", "sh1"])]
        )
        let byDate = computeDayStates(trip).byDate
        #expect(byDate["2025-01-02"]?.startStatus["s1"] == .dirty)
        #expect(byDate["2025-01-02"]?.startStatus["sh1"] == .noWash)
    }

    @Test func missingDayEntriesTreatedAsEmpty() {
        let trip = Trip(
            id: "t1", name: "T", startDate: "2025-01-01", endDate: "2025-01-02",
            garments: [makeSocksGarment("s1", wearDays: 2)], days: [:]
        )
        #expect(captureError { _ = computeDayStates(trip) } == nil)
    }
}

@Suite("computeDayValidation")
struct ComputeDayValidationTests {
    @Test func validWhenWithinLimit() {
        let trip = makeTypedTrip(
            startDate: "2025-01-01", endDate: "2025-01-01",
            garments: [makeSocksGarment("s1", wearDays: 2)],
            days: ["2025-01-01": makeDay(wornGarmentIds: ["s1"])]
        )
        let validation = computeDayValidation(trip, computeDayStates(trip))
        #expect(validation.byDate["2025-01-01"] == true)
    }

    @Test func invalidWhenWornOverLimit() {
        let trip = makeTypedTrip(
            startDate: "2025-01-01", endDate: "2025-01-02",
            garments: [makeSocksGarment("s1", wearDays: 1)],
            days: [
                "2025-01-01": makeDay(wornGarmentIds: ["s1"]),
                "2025-01-02": makeDay(wornGarmentIds: ["s1"])
            ]
        )
        let validation = computeDayValidation(trip, computeDayStates(trip))
        #expect(validation.byDate["2025-01-01"] == true)
        #expect(validation.byDate["2025-01-02"] == false)
    }

    @Test func noWashNeverFlagged() {
        let trip = makeTypedTrip(
            startDate: "2025-01-01", endDate: "2025-01-02",
            garments: [makeShoesGarment("sh1")],
            days: [
                "2025-01-01": makeDay(wornGarmentIds: ["sh1"]),
                "2025-01-02": makeDay(wornGarmentIds: ["sh1"])
            ]
        )
        let validation = computeDayValidation(trip, computeDayStates(trip))
        #expect(validation.byDate["2025-01-01"] == true)
        #expect(validation.byDate["2025-01-02"] == true)
    }

    @Test func emptyDayIsValid() {
        let trip = makeTypedTrip(
            startDate: "2025-01-01", endDate: "2025-01-01",
            garments: [makeSocksGarment("s1", wearDays: 1)],
            days: ["2025-01-01": makeDay()]
        )
        let validation = computeDayValidation(trip, computeDayStates(trip))
        #expect(validation.byDate["2025-01-01"] == true)
    }
}
