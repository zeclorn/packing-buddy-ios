import SwiftUI
import SwiftData
import PackingBuddyCore

/// Home screen: the list of trips, with create/delete. On iPad/Mac this is the
/// primary column of a future split view; on iPhone it's a navigation stack.
struct TripsListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TripModel.createdAt, order: .reverse) private var trips: [TripModel]

    var body: some View {
        NavigationStack {
            List {
                ForEach(trips) { trip in
                    NavigationLink {
                        TripDetailView(trip: trip)
                    } label: {
                        TripRow(trip: trip)
                    }
                }
                .onDelete(perform: deleteTrips)
            }
            .navigationTitle("Trips")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: addTrip) {
                        Label("Add Trip", systemImage: "plus")
                    }
                }
            }
            .overlay {
                if trips.isEmpty {
                    ContentUnavailableView(
                        "No Trips",
                        systemImage: "suitcase",
                        description: Text("Tap + to plan your first trip.")
                    )
                }
            }
        }
    }

    private func addTrip() {
        let trip = TripModel(
            name: "New Trip",
            startDate: AppDates.todayISO(),
            endDate: AppDates.todayISO(offsetDays: 3)
        )
        context.insert(trip)
    }

    private func deleteTrips(at offsets: IndexSet) {
        for index in offsets {
            context.delete(trips[index])
        }
    }
}

/// One row in the trips list: name, date range, and trip length.
struct TripRow: View {
    let trip: TripModel

    private var dayCount: Int {
        guard !trip.startDate.isEmpty, !trip.endDate.isEmpty else { return 0 }
        return countTripDays(trip.startDate, trip.endDate)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(trip.name.isEmpty ? "Untitled Trip" : trip.name)
                .font(.headline)
            HStack(spacing: 6) {
                Image(systemName: "calendar")
                Text("\(AppDates.displayString(fromISO: trip.startDate)) – \(AppDates.displayString(fromISO: trip.endDate))")
                Text("·")
                Text("^[\(dayCount) day](inflect: true)")
            }
            .font(.subheadline)
            .foregroundStyle(.secondary)
        }
        .padding(.vertical, 2)
    }
}

#Preview {
    TripsListView()
        .modelContainer(for: [TripModel.self, GarmentModel.self, DayModel.self], inMemory: true)
}
