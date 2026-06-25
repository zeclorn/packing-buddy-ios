import SwiftUI
import SwiftData
import PackingBuddyCore

/// Add or edit a garment. In add mode it supports bulk creation (quantity);
/// Shoes and Custom garments are automatically no-wash.
struct GarmentFormView: View {
    enum Mode: Equatable {
        case add
        case edit(GarmentModel)
    }

    let trip: TripModel
    let mode: Mode

    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    @State private var type: GarmentType = .socks
    @State private var color: GarmentColor = .black
    @State private var customName = ""
    @State private var wearDays = 2
    @State private var quantity = 1

    private var isNoWash: Bool { type == .shoes || type == .custom }
    private var isEditing: Bool { if case .edit = mode { return true }; return false }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Type", selection: $type) {
                        ForEach(GarmentType.allCases, id: \.self) { Text($0.rawValue).tag($0) }
                    }
                    Picker("Color", selection: $color) {
                        ForEach(GarmentColor.allCases, id: \.self) { color in
                            Label {
                                Text(color.rawValue)
                            } icon: {
                                Circle().fill(color.swatch).frame(width: 16, height: 16)
                            }
                            .tag(color)
                        }
                    }
                    if type == .custom {
                        TextField("Name", text: $customName)
                    }
                }

                if isNoWash {
                    Section {
                        Label("This item never needs washing.", systemImage: "sparkles")
                            .foregroundStyle(.secondary)
                    }
                } else {
                    Section("Laundry") {
                        Stepper(value: $wearDays, in: 1...30) {
                            Text("Wash after ^[\(wearDays) wear](inflect: true)")
                        }
                    }
                }

                if !isEditing {
                    Section {
                        Stepper(value: $quantity, in: 1...20) {
                            Text("Quantity: \(quantity)")
                        }
                    }
                }
            }
            .navigationTitle(isEditing ? "Edit Garment" : "Add Garment")
            #if !os(macOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: save)
                        .accessibilityIdentifier("saveGarment")
                }
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear(perform: loadForEditing)
        }
    }

    private func loadForEditing() {
        guard case .edit(let garment) = mode else { return }
        type = garment.type
        color = garment.color
        customName = garment.customName
        wearDays = garment.wearDaysBeforeDirty ?? 2
    }

    private func save() {
        let noWash = isNoWash
        let wearLimit = noWash ? nil : wearDays
        let name = type == .custom ? customName : ""

        switch mode {
        case .add:
            for _ in 0..<quantity {
                let garment = GarmentModel(
                    type: type,
                    color: color,
                    customName: name,
                    noWashRequired: noWash,
                    wearDaysBeforeDirty: wearLimit
                )
                garment.trip = trip
                context.insert(garment)
            }
        case .edit(let garment):
            garment.type = type
            garment.color = color
            garment.customName = name
            garment.noWashRequired = noWash
            garment.wearDaysBeforeDirty = wearLimit
        }
        dismiss()
    }
}
