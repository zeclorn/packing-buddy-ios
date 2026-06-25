import SwiftUI
import SwiftData
import PackingBuddyCore

/// Trip hub: edit the trip's name and dates, see planning progress, and jump to
/// the suitcase or the day planner.
struct TripDetailView: View {
    @Bindable var trip: TripModel

    @State private var exportDocument: JSONDocument?
    @State private var showingExporter = false

    private var startBinding: Binding<Date> {
        Binding(
            get: { AppDates.date(fromISO: trip.startDate) },
            set: { trip.startDate = AppDates.iso(fromDate: $0) }
        )
    }

    private var endBinding: Binding<Date> {
        Binding(
            get: { AppDates.date(fromISO: trip.endDate) },
            set: { trip.endDate = AppDates.iso(fromDate: $0) }
        )
    }

    private var dates: [String] {
        guard !trip.startDate.isEmpty, !trip.endDate.isEmpty, trip.startDate <= trip.endDate else { return [] }
        return enumerateDates(trip.startDate, trip.endDate)
    }

    /// Days with at least one garment assigned in any slot.
    private var plannedCount: Int {
        let snapshot = trip.snapshot()
        return dates.filter { !getCombinedWornGarmentIds(snapshot.days[$0]).isEmpty }.count
    }

    /// Number of days where a garment is worn past its wear limit (engine-driven).
    private var overWearDayCount: Int {
        let snapshot = trip.snapshot()
        let validation = computeDayValidation(snapshot, computeDayStates(snapshot))
        return dates.filter { validation.byDate[$0] == false }.count
    }

    var body: some View {
        Form {
            Section("Trip") {
                TextField("Name", text: $trip.name)
                DatePicker("Start", selection: startBinding, displayedComponents: .date)
                DatePicker("End", selection: endBinding, in: startBinding.wrappedValue..., displayedComponents: .date)
            }

            Section("Progress") {
                let total = dates.count
                if total > 0 {
                    VStack(alignment: .leading, spacing: 6) {
                        ProgressView(value: Double(plannedCount), total: Double(total))
                        Text("\(plannedCount) of ^[\(total) day](inflect: true) planned")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                LabeledContent("Garments", value: "\(trip.garments?.count ?? 0)")
                if overWearDayCount > 0 {
                    Label(
                        "^[\(overWearDayCount) day](inflect: true) wear a garment past its limit",
                        systemImage: "exclamationmark.triangle.fill"
                    )
                    .font(.caption)
                    .foregroundStyle(.orange)
                    .accessibilityIdentifier("overWearWarning")
                }
            }

            Section {
                NavigationLink {
                    SuitcaseView(trip: trip)
                } label: {
                    Label("Suitcase", systemImage: "suitcase.rolling")
                }
                .accessibilityIdentifier("suitcaseLink")
                NavigationLink {
                    DaysListView(trip: trip)
                } label: {
                    Label("Plan Days", systemImage: "calendar")
                }
                .accessibilityIdentifier("planDaysLink")
            }

            Section {
                Button {
                    exportTrip()
                } label: {
                    Label("Export Trip (JSON)", systemImage: "square.and.arrow.up")
                }
                .accessibilityIdentifier("exportTrip")
            } footer: {
                Text("Exports a Packing Buddy file compatible with the web app.")
            }
        }
        .navigationTitle(trip.name.isEmpty ? "Trip" : trip.name)
        #if !os(macOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .fileExporter(
            isPresented: $showingExporter,
            document: exportDocument,
            contentType: .json,
            defaultFilename: trip.snapshot().entireTripExportFilename
        ) { _ in }
    }

    private func exportTrip() {
        guard let data = try? trip.snapshot().entireTripExportPayload().prettyData() else { return }
        exportDocument = JSONDocument(data: data)
        showingExporter = true
    }
}
