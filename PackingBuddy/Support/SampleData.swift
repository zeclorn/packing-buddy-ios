import Foundation
import SwiftData
import PackingBuddyCore

#if DEBUG
/// DEBUG-only helper for manual testing and previews. Seeds a sample trip when
/// the app is launched with the `-seedSample` argument and the store is empty.
/// Inert in normal use and excluded from release builds entirely.
enum SampleData {
    static func seedIfRequested(into context: ModelContext) {
        guard CommandLine.arguments.contains("-seedSample") else { return }
        let existing = (try? context.fetch(FetchDescriptor<TripModel>())) ?? []
        guard existing.isEmpty else { return }

        let trip = TripModel(
            name: "Paris Weekend",
            startDate: AppDates.todayISO(),
            endDate: AppDates.todayISO(offsetDays: 3)
        )
        context.insert(trip)

        let garments = [
            GarmentModel(type: .shoes, color: .brown, noWashRequired: true),
            GarmentModel(type: .socks, color: .white, noWashRequired: false, wearDaysBeforeDirty: 1),
            GarmentModel(type: .socks, color: .navy, noWashRequired: false, wearDaysBeforeDirty: 1),
            GarmentModel(type: .pants, color: .navy, noWashRequired: false, wearDaysBeforeDirty: 3),
            GarmentModel(type: .shortSleeveShirt, color: .blue, noWashRequired: false, wearDaysBeforeDirty: 2),
            GarmentModel(type: .jacket, color: .olive, noWashRequired: true)
        ]
        for garment in garments {
            garment.trip = trip
            context.insert(garment)
        }

        // Plan the first day so progress and indicators show real data.
        let firstDate = AppDates.todayISO()
        let day = DayModel(
            date: firstDate,
            wornGarmentIds: [garments[0].id, garments[1].id, garments[3].id, garments[4].id],
            laundryDay: false,
            locationActivity: "Louvre + Seine walk"
        )
        day.trip = trip
        context.insert(day)
    }
}
#endif
