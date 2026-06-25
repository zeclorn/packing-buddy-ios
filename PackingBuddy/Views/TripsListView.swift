import SwiftUI
import SwiftData
import PackingBuddyCore

/// Home screen: the list of trips, with create/delete/import. On iPad/Mac this is
/// the primary column of a future split view; on iPhone it's a navigation stack.
struct TripsListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TripModel.createdAt, order: .reverse) private var trips: [TripModel]

    @State private var showingImporter = false
    @State private var importError: ImportAlert?

    var body: some View {
        NavigationStack {
            List {
                ForEach(trips) { trip in
                    NavigationLink {
                        TripDetailView(trip: trip)
                    } label: {
                        TripRow(trip: trip)
                    }
                    .accessibilityIdentifier("tripRow")
                }
                .onDelete(perform: deleteTrips)
            }
            .navigationTitle("Trips")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: addTrip) {
                        Label("Add Trip", systemImage: "plus")
                    }
                    .accessibilityIdentifier("addTrip")
                }
                ToolbarItem(placement: .secondaryAction) {
                    Button {
                        showingImporter = true
                    } label: {
                        Label("Import Trip", systemImage: "square.and.arrow.down")
                    }
                    .accessibilityIdentifier("importTrip")
                }
            }
            .overlay {
                if trips.isEmpty {
                    ContentUnavailableView(
                        "No Trips",
                        systemImage: "suitcase",
                        description: Text("Tap + to plan your first trip, or import one.")
                    )
                }
            }
            .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.json]) { result in
                handleImport(result)
            }
            .alert(item: $importError) { alert in
                Alert(title: Text(alert.title), message: Text(alert.message), dismissButton: .default(Text("OK")))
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

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            do {
                switch try TripPersistence.parse(contentsOf: url) {
                case .trip(let trip):
                    TripPersistence.insert(trip, into: context)
                case .suitcase:
                    importError = ImportAlert(
                        title: "Suitcase File",
                        message: "This file is a suitcase export. Open a trip and import it from the Suitcase screen."
                    )
                }
            } catch {
                importError = ImportAlert(title: "Import Failed", message: error.localizedDescription)
            }
        case .failure(let error):
            importError = ImportAlert(title: "Import Failed", message: error.localizedDescription)
        }
    }
}

/// A lightweight identifiable alert payload for import errors.
struct ImportAlert: Identifiable {
    let id = UUID()
    let title: String
    let message: String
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
