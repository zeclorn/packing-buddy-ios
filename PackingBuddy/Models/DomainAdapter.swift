import Foundation
import SwiftData
import PackingBuddyCore

// Bridges the persisted SwiftData models and the pure value model that the rules
// engine in PackingBuddyCore operates on. The engine never touches @Model objects
// directly — it works on these immutable snapshots, keeping it pure and testable.

extension TripModel {
    /// A value snapshot of this trip suitable for the rules engine and JSON export.
    func snapshot() -> PackingBuddyCore.Trip {
        let domainGarments = (garments ?? []).map { garment in
            PackingBuddyCore.Garment(
                id: garment.id,
                type: garment.type,
                color: garment.color,
                customName: garment.customName,
                noWashRequired: garment.noWashRequired,
                wearDaysBeforeDirty: garment.wearDaysBeforeDirty
            )
        }

        var domainDays: [String: PackingBuddyCore.Day] = [:]
        for day in (days ?? []) {
            domainDays[day.date] = PackingBuddyCore.Day(
                wornGarmentIds: day.wornGarmentIds,
                eveningWornGarmentIds: day.eveningWornGarmentIds,
                accessoryWornGarmentIds: day.accessoryWornGarmentIds,
                eveningAttire: day.eveningAttire,
                accessories: day.accessories,
                laundryDay: day.laundryDay,
                locationActivity: day.locationActivity
            )
        }

        return PackingBuddyCore.Trip(
            id: id,
            name: name,
            startDate: startDate,
            endDate: endDate,
            garments: domainGarments,
            days: domainDays
        )
    }

    /// The garment lookup used by views to resolve ids coming out of the engine.
    var garmentsById: [String: GarmentModel] {
        Dictionary((garments ?? []).map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// The day record for `date`, creating and inserting one if it doesn't exist.
    @discardableResult
    func day(for date: String, in context: ModelContext) -> DayModel {
        if let existing = (days ?? []).first(where: { $0.date == date }) {
            return existing
        }
        let newDay = DayModel(date: date)
        newDay.trip = self
        context.insert(newDay)
        return newDay
    }
}
