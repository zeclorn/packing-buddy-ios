import SwiftUI
import SwiftData
import PackingBuddyCore

/// The suitcase: every garment for the trip, grouped by type, with add / edit /
/// delete. Tapping a garment opens it for editing; the + button bulk-adds.
struct SuitcaseView: View {
    @Bindable var trip: TripModel
    @Environment(\.modelContext) private var context

    @State private var showingAdd = false
    @State private var editingGarment: GarmentModel?

    private var groups: [(type: GarmentType, items: [GarmentModel])] {
        let all = trip.garments ?? []
        return GarmentType.allCases.compactMap { type in
            let items = all.filter { $0.type == type }
            return items.isEmpty ? nil : (type, items)
        }
    }

    var body: some View {
        List {
            ForEach(groups, id: \.type) { group in
                Section(group.type.rawValue) {
                    ForEach(group.items) { garment in
                        Button {
                            editingGarment = garment
                        } label: {
                            GarmentRow(garment: garment)
                        }
                        .buttonStyle(.plain)
                    }
                    .onDelete { offsets in delete(group.items, at: offsets) }
                }
            }
        }
        .overlay {
            if (trip.garments ?? []).isEmpty {
                ContentUnavailableView(
                    "Empty Suitcase",
                    systemImage: "suitcase.rolling",
                    description: Text("Tap + to add the clothes you're bringing.")
                )
            }
        }
        .navigationTitle("Suitcase")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    showingAdd = true
                } label: {
                    Label("Add Garment", systemImage: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAdd) {
            GarmentFormView(trip: trip, mode: .add)
        }
        .sheet(item: $editingGarment) { garment in
            GarmentFormView(trip: trip, mode: .edit(garment))
        }
    }

    private func delete(_ items: [GarmentModel], at offsets: IndexSet) {
        for index in offsets {
            context.delete(items[index])
        }
    }
}

/// A single garment row: color swatch, name, and laundry summary.
struct GarmentRow: View {
    let garment: GarmentModel

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(garment.color.swatch)
                .frame(width: 24, height: 24)
                .overlay(Circle().strokeBorder(.quaternary))
            VStack(alignment: .leading, spacing: 2) {
                Text(garment.displayName)
                    .foregroundStyle(.primary)
                if !garment.wearDescription.isEmpty {
                    Text(garment.wearDescription)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .contentShape(Rectangle())
    }
}
