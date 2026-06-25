import SwiftUI
import SwiftData
import PackingBuddyCore

/// Plan a single day: choose one garment per type for daytime, optionally add
/// evening attire and accessories, toggle a laundry day, and note the
/// location/activity. Garments that are dirty at the start of this day are
/// flagged (using the rules engine's start-of-day status) so over-wears are
/// visible while planning.
struct PlanDayView: View {
    let trip: TripModel
    @Bindable var day: DayModel
    let dayStates: DayStatesResult

    @Environment(\.dismiss) private var dismiss

    private var garments: [GarmentModel] { trip.garments ?? [] }
    private var garmentsById: [String: GarmentModel] { trip.garmentsById }

    /// Daytime types are everything except accessories (Jacket/Hats) and Custom.
    private var daytimeTypes: [GarmentType] {
        let present = Set(garments.map(\.type))
        return GarmentType.allCases.filter {
            present.contains($0) && !accessoryGarmentTypes.contains($0) && $0 != .custom
        }
    }

    private var eveningGarments: [GarmentModel] {
        garments.filter { EveningSlotTypes.bottoms.contains($0.type) || EveningSlotTypes.tops.contains($0.type) }
    }

    private var accessoryGarments: [GarmentModel] {
        garments.filter { accessoryGarmentTypes.contains($0.type) }
    }

    private func status(_ id: String) -> GarmentStatus? {
        dayStates.byDate[day.date]?.startStatus[id]
    }

    var body: some View {
        NavigationStack {
            Form {
                if garments.isEmpty {
                    ContentUnavailableView(
                        "No Garments",
                        systemImage: "suitcase",
                        description: Text("Add garments to the suitcase before planning a day.")
                    )
                } else {
                    daytimeSection
                    eveningSection
                    accessoriesSection
                    settingsSection
                }
            }
            .navigationTitle(AppDates.displayString(fromISO: day.date))
            #if !os(macOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    // MARK: Daytime — one garment per type

    private var daytimeSection: some View {
        Section("Daytime") {
            ForEach(daytimeTypes, id: \.self) { type in
                Picker(type.rawValue, selection: daytimeBinding(for: type)) {
                    Text("None").tag("")
                    ForEach(garments.filter { $0.type == type }) { garment in
                        Text(optionLabel(garment)).tag(garment.id)
                    }
                }
            }
        }
    }

    private func daytimeBinding(for type: GarmentType) -> Binding<String> {
        Binding(
            get: { day.wornGarmentIds.first { garmentsById[$0]?.type == type } ?? "" },
            set: { newID in
                day.wornGarmentIds.removeAll { garmentsById[$0]?.type == type }
                if !newID.isEmpty { day.wornGarmentIds.append(newID) }
            }
        )
    }

    // MARK: Evening attire

    @ViewBuilder
    private var eveningSection: some View {
        Section {
            Toggle("Evening attire", isOn: $day.eveningAttire)
            if day.eveningAttire {
                if eveningGarments.isEmpty {
                    Text("No dress garments in the suitcase.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(eveningGarments) { garment in
                        selectableRow(garment, isSelected: day.eveningWornGarmentIds.contains(garment.id)) {
                            toggle(garment.id, in: \.eveningWornGarmentIds)
                        }
                    }
                }
            }
        }
    }

    // MARK: Accessories

    @ViewBuilder
    private var accessoriesSection: some View {
        Section {
            Toggle("Accessories", isOn: $day.accessories)
            if day.accessories {
                if accessoryGarments.isEmpty {
                    Text("No jackets or hats in the suitcase.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(accessoryGarments) { garment in
                        selectableRow(garment, isSelected: day.accessoryWornGarmentIds.contains(garment.id)) {
                            toggle(garment.id, in: \.accessoryWornGarmentIds)
                        }
                    }
                }
            }
        }
    }

    // MARK: Day settings

    private var settingsSection: some View {
        Section("Day") {
            Toggle("Laundry day", isOn: $day.laundryDay)
                .accessibilityIdentifier("laundryToggle")
            TextField("Location / activity", text: $day.locationActivity)
                .accessibilityIdentifier("locationField")
        }
    }

    // MARK: Shared pieces

    private func selectableRow(_ garment: GarmentModel, isSelected: Bool, toggle: @escaping () -> Void) -> some View {
        Button(action: toggle) {
            HStack(spacing: 12) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
                Circle().fill(garment.color.swatch).frame(width: 18, height: 18)
                    .overlay(Circle().strokeBorder(.quaternary))
                Text(garment.displayName)
                    .foregroundStyle(.primary)
                Spacer()
                statusBadge(for: garment.id)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func optionLabel(_ garment: GarmentModel) -> String {
        if let status = status(garment.id), status == .dirty {
            return "\(garment.color.rawValue) (dirty)"
        }
        return garment.color.rawValue
    }

    @ViewBuilder
    private func statusBadge(for id: String) -> some View {
        if let status = status(id), status != .noWash {
            Text(status.label)
                .font(.caption2.weight(.medium))
                .foregroundStyle(status.tint)
        }
    }

    private func toggle(_ id: String, in keyPath: ReferenceWritableKeyPath<DayModel, [String]>) {
        if let index = day[keyPath: keyPath].firstIndex(of: id) {
            day[keyPath: keyPath].remove(at: index)
        } else {
            day[keyPath: keyPath].append(id)
        }
    }
}
