import Foundation
import SwiftData
import PackingBuddyCore

// Bridges parsed import results (PackingBuddyCore value types) into SwiftData
// models, and reads files back out for export.

enum TripPersistence {
    /// Inserts a normalized domain trip as fresh SwiftData models and returns it.
    /// A new TripModel id is generated to avoid collisions; garment ids are kept
    /// as-is because day slots reference them.
    @discardableResult
    static func insert(_ trip: PackingBuddyCore.Trip, into context: ModelContext) -> TripModel {
        let model = TripModel(
            name: trip.name,
            startDate: trip.startDate,
            endDate: trip.endDate
        )
        context.insert(model)

        for garment in trip.garments {
            let g = GarmentModel(
                id: garment.id,
                type: garment.type,
                color: garment.color,
                customName: garment.customName,
                noWashRequired: garment.noWashRequired,
                wearDaysBeforeDirty: garment.wearDaysBeforeDirty
            )
            g.trip = model
            context.insert(g)
        }

        for (date, day) in trip.days {
            let d = DayModel(
                date: date,
                wornGarmentIds: day.wornGarmentIds,
                eveningWornGarmentIds: day.eveningWornGarmentIds,
                accessoryWornGarmentIds: day.accessoryWornGarmentIds,
                eveningAttire: day.eveningAttire,
                accessories: day.accessories,
                laundryDay: day.laundryDay,
                locationActivity: day.locationActivity
            )
            d.trip = model
            context.insert(d)
        }

        return model
    }

    /// Merges suitcase garments into an existing trip. Garments whose id already
    /// exists are skipped so re-importing the same suitcase is idempotent.
    static func mergeSuitcase(_ garments: [PackingBuddyCore.Garment], into trip: TripModel, context: ModelContext) {
        let existingIds = Set((trip.garments ?? []).map(\.id))
        for garment in garments where !existingIds.contains(garment.id) {
            let g = GarmentModel(
                id: garment.id,
                type: garment.type,
                color: garment.color,
                customName: garment.customName,
                noWashRequired: garment.noWashRequired,
                wearDaysBeforeDirty: garment.wearDaysBeforeDirty
            )
            g.trip = trip
            context.insert(g)
        }
    }

    /// Reads a security-scoped file URL (as produced by `.fileImporter`) and
    /// parses it into an import result.
    static func parse(contentsOf url: URL) throws -> ImportResult {
        let needsScope = url.startAccessingSecurityScopedResource()
        defer { if needsScope { url.stopAccessingSecurityScopedResource() } }
        let data = try Data(contentsOf: url)
        let json = try JSONValue(data: data)
        return try parseImportPayload(json)
    }
}
