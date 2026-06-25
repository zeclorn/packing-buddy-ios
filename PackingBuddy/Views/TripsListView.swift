import SwiftUI
import SwiftData
import PackingBuddyCore

/// Home screen: a sidebar of trips beside the selected trip's detail. On iPad and
/// Mac this is a two-column split view; on iPhone it collapses to a navigation
/// stack (sidebar first, pushing the detail when a trip is chosen).
struct TripsListView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \TripModel.createdAt, order: .reverse) private var trips: [TripModel]

    @State private var selectedTripID: PersistentIdentifier?
    @State private var showingImporter = false
    @State private var importError: ImportAlert?

    private var selectedTrip: TripModel? {
        guard let id = selectedTripID else { return nil }
        return trips.first { $0.persistentModelID == id }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedTripID) {
                ForEach(trips) { trip in
                    TripRow(trip: trip)
                        .tag(trip.persistentModelID)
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
        } detail: {
            NavigationStack {
                if let trip = selectedTrip {
                    TripDetailView(trip: trip)
                } else {
                    ContentUnavailableView(
                        "Select a Trip",
                        systemImage: "suitcase.rolling",
                        description: Text("Choose a trip from the list, or create a new one.")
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
        selectedTripID = trip.persistentModelID
    }

    private func deleteTrips(at offsets: IndexSet) {
        for index in offsets {
            if trips[index].persistentModelID == selectedTripID {
                selectedTripID = nil
            }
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
