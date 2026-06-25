import Foundation
import SwiftData
import PackingBuddyCore

// Persisted SwiftData models. Shapes are kept CloudKit-safe so sync can be turned
// on later without a migration: every stored property has a default, every
// relationship is optional with an explicit inverse, and there are no unique
// constraints (de-duplication happens in app logic on import).

@Model
final class TripModel {
    var id: String = UUID().uuidString
    var name: String = ""
    var startDate: String = ""
    var endDate: String = ""
    var createdAt: Date = Date.now

    @Relationship(deleteRule: .cascade, inverse: \GarmentModel.trip)
    var garments: [GarmentModel]? = []

    @Relationship(deleteRule: .cascade, inverse: \DayModel.trip)
    var days: [DayModel]? = []

    init(
        id: String = UUID().uuidString,
        name: String = "",
        startDate: String = "",
        endDate: String = "",
        createdAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.startDate = startDate
        self.endDate = endDate
        self.createdAt = createdAt
    }
}

@Model
final class GarmentModel {
    var id: String = UUID().uuidString
    var typeRaw: String = GarmentType.custom.rawValue
    var colorRaw: String = GarmentColor.black.rawValue
    var customName: String = ""
    var noWashRequired: Bool = false
    var wearDaysBeforeDirty: Int?
    var trip: TripModel?

    init(
        id: String = UUID().uuidString,
        type: GarmentType = .custom,
        color: GarmentColor = .black,
        customName: String = "",
        noWashRequired: Bool = false,
        wearDaysBeforeDirty: Int? = nil
    ) {
        self.id = id
        self.typeRaw = type.rawValue
        self.colorRaw = color.rawValue
        self.customName = customName
        self.noWashRequired = noWashRequired
        self.wearDaysBeforeDirty = wearDaysBeforeDirty
    }

    var type: GarmentType {
        get { GarmentType(rawValue: typeRaw) ?? .custom }
        set { typeRaw = newValue.rawValue }
    }

    var color: GarmentColor {
        get { GarmentColor(rawValue: colorRaw) ?? .black }
        set { colorRaw = newValue.rawValue }
    }
}

@Model
final class DayModel {
    var date: String = ""
    var wornGarmentIds: [String] = []
    var eveningWornGarmentIds: [String] = []
    var accessoryWornGarmentIds: [String] = []
    var eveningAttire: Bool = false
    var accessories: Bool = false
    var laundryDay: Bool = false
    var locationActivity: String = ""
    var trip: TripModel?

    init(
        date: String = "",
        wornGarmentIds: [String] = [],
        eveningWornGarmentIds: [String] = [],
        accessoryWornGarmentIds: [String] = [],
        eveningAttire: Bool = false,
        accessories: Bool = false,
        laundryDay: Bool = false,
        locationActivity: String = ""
    ) {
        self.date = date
        self.wornGarmentIds = wornGarmentIds
        self.eveningWornGarmentIds = eveningWornGarmentIds
        self.accessoryWornGarmentIds = accessoryWornGarmentIds
        self.eveningAttire = eveningAttire
        self.accessories = accessories
        self.laundryDay = laundryDay
        self.locationActivity = locationActivity
    }
}
