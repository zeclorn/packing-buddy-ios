import SwiftUI
import SwiftData

@main
struct PackingBuddyApp: App {
    // Local-on-device store for now. When an Apple Developer account + iCloud
    // container are ready, this is where CloudKit sync gets switched on via a
    // ModelConfiguration with `cloudKitDatabase:` — the @Model shapes are already
    // CloudKit-safe, so no data migration is required.
    let container: ModelContainer = {
        do {
            // UI tests pass `-uiTesting` to get a clean in-memory store so runs
            // are deterministic and never touch the user's real data.
            let inMemory = CommandLine.arguments.contains("-uiTesting")
            let config = ModelConfiguration(isStoredInMemoryOnly: inMemory)
            let container = try ModelContainer(
                for: TripModel.self, GarmentModel.self, DayModel.self,
                configurations: config
            )
            #if DEBUG
            SampleData.seedIfRequested(into: container.mainContext)
            #endif
            return container
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            TripsListView()
        }
        .modelContainer(container)
    }
}
