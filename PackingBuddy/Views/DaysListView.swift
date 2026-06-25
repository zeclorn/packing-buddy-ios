import SwiftUI
import SwiftData
import PackingBuddyCore

/// The day-by-day planner: one row per trip day showing what's planned plus
/// laundry / over-wear indicators derived from the rules engine. Tapping a day
/// opens the Plan Day editor.
struct DaysListView: View {
    @Bindable var trip: TripModel
    @Environment(\.modelContext) private var context

    @State private var selectedDay: DayModel?

    private var dates: [String] {
        guard !trip.startDate.isEmpty, !trip.endDate.isEmpty, trip.startDate <= trip.endDate else { return [] }
        return enumerateDates(trip.startDate, trip.endDate)
    }

    var body: some View {
        // Recomputed each render so indicators stay in sync with edits.
        let snapshot = trip.snapshot()
        let states = computeDayStates(snapshot)
        let validation = computeDayValidation(snapshot, states)

        List {
            ForEach(dates, id: \.self) { date in
                Button {
                    selectedDay = trip.day(for: date, in: context)
                } label: {
                    DayRow(
                        day: dayModel(for: date),
                        date: date,
                        isValid: validation.byDate[date] ?? true
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("dayRow")
            }
        }
        .navigationTitle("Plan Days")
        .overlay {
            if dates.isEmpty {
                ContentUnavailableView(
                    "No Dates",
                    systemImage: "calendar.badge.exclamationmark",
                    description: Text("Set the trip's start and end dates first.")
                )
            }
        }
        .sheet(item: $selectedDay) { day in
            PlanDayView(trip: trip, day: day, dayStates: states)
        }
    }

    private func dayModel(for date: String) -> DayModel? {
        (trip.days ?? []).first { $0.date == date }
    }
}

/// One row in the day planner.
struct DayRow: View {
    let day: DayModel?
    let date: String
    let isValid: Bool

    private var assignedCount: Int {
        guard let day else { return 0 }
        var count = day.wornGarmentIds.count
        if day.eveningAttire { count += day.eveningWornGarmentIds.count }
        if day.accessories { count += day.accessoryWornGarmentIds.count }
        return count
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(AppDates.weekdayString(fromISO: date))
                    .font(.headline)
                Text(AppDates.displayString(fromISO: date))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer()

            if day?.laundryDay == true {
                Image(systemName: "washer.fill")
                    .foregroundStyle(.blue)
                    .help("Laundry day")
            }
            if !isValid {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
                    .help("A garment is worn past its wear limit")
            }

            if assignedCount > 0 {
                Text("^[\(assignedCount) item](inflect: true)")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            } else {
                Text("Empty")
                    .font(.subheadline)
                    .foregroundStyle(.tertiary)
            }

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
    }
}
