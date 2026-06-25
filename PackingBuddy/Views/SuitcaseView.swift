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
    @State private var exportDocument: JSONDocument?
    @State private var showingExporter = false
    @State private var showingImporter = false
    @State private var importError: ImportAlert?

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
                .accessibilityIdentifier("addGarment")
            }
            ToolbarItem(placement: .secondaryAction) {
                Menu {
                    Button {
                        showingImporter = true
                    } label: {
                        Label("Import Suitcase", systemImage: "square.and.arrow.down")
                    }
                    Button {
                        exportSuitcase()
                    } label: {
                        Label("Export Suitcase", systemImage: "square.and.arrow.up")
                    }
                    .disabled((trip.garments ?? []).isEmpty)
                } label: {
                    Label("More", systemImage: "ellipsis.circle")
                }
            }
        }
        .sheet(isPresented: $showingAdd) {
            GarmentFormView(trip: trip, mode: .add)
        }
        .sheet(item: $editingGarment) { garment in
            GarmentFormView(trip: trip, mode: .edit(garment))
        }
        .fileExporter(
            isPresented: $showingExporter,
            document: exportDocument,
            contentType: .json,
            defaultFilename: trip.snapshot().suitcaseExportFilename
        ) { _ in }
        .fileImporter(isPresented: $showingImporter, allowedContentTypes: [.json]) { result in
            handleImport(result)
        }
        .alert(item: $importError) { alert in
            Alert(title: Text(alert.title), message: Text(alert.message), dismissButton: .default(Text("OK")))
        }
    }

    private func exportSuitcase() {
        guard let data = try? trip.snapshot().suitcaseExportPayload().prettyData() else { return }
        exportDocument = JSONDocument(data: data)
        showingExporter = true
    }

    private func handleImport(_ result: Result<URL, Error>) {
        switch result {
        case .success(let url):
            do {
                switch try TripPersistence.parse(contentsOf: url) {
                case .suitcase(let garments):
                    TripPersistence.mergeSuitcase(garments, into: trip, context: context)
                case .trip:
                    importError = ImportAlert(
                        title: "Trip File",
                        message: "This file is a full trip export. Import it from the Trips list instead."
                    )
                }
            } catch {
                importError = ImportAlert(title: "Import Failed", message: error.localizedDescription)
            }
        case .failure(let error):
            importError = ImportAlert(title: "Import Failed", message: error.localizedDescription)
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
