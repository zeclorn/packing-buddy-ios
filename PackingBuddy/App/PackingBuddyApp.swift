import SwiftUI
import SwiftData

@main
struct PackingBuddyApp: App {
    let container: ModelContainer = PackingBuddyApp.makeContainer()

    var body: some Scene {
        WindowGroup {
            TripsListView()
        }
        .modelContainer(container)
    }

    /// Builds the SwiftData store. Trips sync via CloudKit when the app is
    /// properly signed with the iCloud entitlement (and the user is signed into
    /// iCloud); otherwise it transparently falls back to an on-device store so
    /// unsigned builds, the simulator, and accounts without the entitlement all
    /// still work. UI tests use an isolated in-memory store.
    private static func makeContainer() -> ModelContainer {
        let schema = Schema([TripModel.self, GarmentModel.self, DayModel.self])

        // UI tests pass `-uiTesting` for a clean, isolated store that never
        // touches the user's real (or cloud) data.
        if CommandLine.arguments.contains("-uiTesting") {
            let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            return makeContainer(schema: schema, configurations: config)
        }

        // Prefer a CloudKit-backed store so trips sync across the user's devices.
        let cloudConfig = ModelConfiguration(schema: schema, cloudKitDatabase: .automatic)
        if let cloud = try? ModelContainer(for: schema, configurations: cloudConfig) {
            seedIfNeeded(cloud)
            return cloud
        }

        // Fall back to a purely local store when CloudKit can't be set up
        // (e.g. an unsigned build or an account without the iCloud entitlement).
        let localConfig = ModelConfiguration(schema: schema, cloudKitDatabase: .none)
        return makeContainer(schema: schema, configurations: localConfig)
    }

    private static func makeContainer(schema: Schema, configurations: ModelConfiguration) -> ModelContainer {
        do {
            let container = try ModelContainer(for: schema, configurations: configurations)
            seedIfNeeded(container)
            return container
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }

    private static func seedIfNeeded(_ container: ModelContainer) {
        #if DEBUG
        SampleData.seedIfRequested(into: container.mainContext)
        #endif
    }
}
