import Foundation

// The wear/laundry rules engine — port of computeDayStates / computeDayValidation
// / getCombinedWornGarmentIds from logic.js. Operates purely on value snapshots.

/// Garment status and wear counts at the *start* of a single day.
public struct DayState: Equatable, Sendable {
    public var startWearCount: [String: Int]
    public var startStatus: [String: GarmentStatus]

    public init(startWearCount: [String: Int], startStatus: [String: GarmentStatus]) {
        self.startWearCount = startWearCount
        self.startStatus = startStatus
    }
}

/// Result of `computeDayStates`, keyed by ISO date.
public struct DayStatesResult: Equatable, Sendable {
    public var byDate: [String: DayState]
    public init(byDate: [String: DayState]) { self.byDate = byDate }
}

/// Result of `computeDayValidation`: per-date validity (no over-limit wears).
public struct DayValidationResult: Equatable, Sendable {
    public var byDate: [String: Bool]
    public init(byDate: [String: Bool]) { self.byDate = byDate }
}

private let emptyDay = Day()

/// All garment ids worn on a day across the regular, evening (when attire is on),
/// and accessory (when accessories is on) slots, de-duplicated in slot order.
public func getCombinedWornGarmentIds(_ day: Day?) -> [String] {
    guard let day else { return [] }
    var ids = day.wornGarmentIds
    if day.eveningAttire { ids += day.eveningWornGarmentIds }
    if day.accessories { ids += day.accessoryWornGarmentIds }
    return orderedUnique(ids)
}

/// Walks the trip day by day, tracking each garment's running wear count and
/// deriving its clean/dirty/no-wash status at the start of each day. Laundry days
/// reset the wear count of every washable garment *not* worn that same day.
public func computeDayStates(_ trip: Trip) -> DayStatesResult {
    let dates = enumerateDates(trip.startDate, trip.endDate)
    let garmentsById = Dictionary(trip.garments.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

    var runningWear: [String: Int] = [:]
    for garment in trip.garments { runningWear[garment.id] = 0 }

    var byDate: [String: DayState] = [:]
    for date in dates {
        let day = trip.days[date] ?? emptyDay
        let startWearCount = runningWear

        var startStatus: [String: GarmentStatus] = [:]
        for garment in trip.garments {
            if garment.noWashRequired {
                startStatus[garment.id] = .noWash
            } else if (startWearCount[garment.id] ?? 0) >= (garment.wearDaysBeforeDirty ?? .max) {
                startStatus[garment.id] = .dirty
            } else {
                startStatus[garment.id] = .clean
            }
        }
        byDate[date] = DayState(startWearCount: startWearCount, startStatus: startStatus)

        let wornSet = Set(getCombinedWornGarmentIds(day))
        for garmentId in wornSet {
            guard let garment = garmentsById[garmentId], !garment.noWashRequired else { continue }
            runningWear[garmentId, default: 0] += 1
        }

        if day.laundryDay {
            for garment in trip.garments where !garment.noWashRequired {
                if !wornSet.contains(garment.id) {
                    runningWear[garment.id] = 0
                }
            }
        }
    }

    return DayStatesResult(byDate: byDate)
}

/// Marks a day invalid if any washable garment worn that day was already at or
/// past its wear limit when the day started (i.e. worn while dirty).
public func computeDayValidation(_ trip: Trip, _ dayStates: DayStatesResult) -> DayValidationResult {
    let garmentsById = Dictionary(trip.garments.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    var byDate: [String: Bool] = [:]

    for date in enumerateDates(trip.startDate, trip.endDate) {
        let day = trip.days[date] ?? emptyDay
        guard let state = dayStates.byDate[date] else {
            byDate[date] = true
            continue
        }
        let hasViolation = getCombinedWornGarmentIds(day).contains { garmentId in
            guard let garment = garmentsById[garmentId], !garment.noWashRequired else { return false }
            return (state.startWearCount[garmentId] ?? 0) >= (garment.wearDaysBeforeDirty ?? .max)
        }
        byDate[date] = !hasViolation
    }

    return DayValidationResult(byDate: byDate)
}
