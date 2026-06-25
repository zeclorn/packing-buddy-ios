// Domain model — typed port of the constants and shapes in the web app's logic.js.

/// The fixed set of garment types the planner understands. Raw values match the
/// web app's `GARMENT_TYPES` strings exactly so JSON round-trips byte-for-byte.
public enum GarmentType: String, CaseIterable, Codable, Sendable {
    case shoes = "Shoes"
    case socks = "Socks"
    case underwear = "Underwear"
    case shorts = "Shorts"
    case pants = "Pants"
    case skirt = "Skirt"
    case shortSleeveShirt = "Short Sleeve Shirt"
    case longSleeveShirt = "Long Sleeve Shirt"
    case dress = "Dress"
    case jacket = "Jacket"
    case hats = "Hats"
    case dressSlacks = "Dress Slacks"
    case dressSkirt = "Dress Skirt"
    case dressShirt = "Dress Shirt"
    case dinnerDress = "Dinner Dress"
    case custom = "Custom"
}

/// The fixed color palette. Raw values match the web app's `GARMENT_COLORS`.
public enum GarmentColor: String, CaseIterable, Codable, Sendable {
    case black = "Black"
    case white = "White"
    case gray = "Gray"
    case navy = "Navy"
    case blue = "Blue"
    case lightBlue = "Light Blue"
    case red = "Red"
    case burgundy = "Burgundy"
    case green = "Green"
    case olive = "Olive"
    case yellow = "Yellow"
    case orange = "Orange"
    case brown = "Brown"
    case tan = "Tan"
    case purple = "Purple"
    case pink = "Pink"
}

/// Garment types that occupy the accessory slot (Jacket / Hats).
public let accessoryGarmentTypes: Set<GarmentType> = [.jacket, .hats]

/// Garment types valid in the evening-attire slot, split into bottoms and tops.
public enum EveningSlotTypes {
    public static let bottoms: Set<GarmentType> = [.dressSlacks, .dressSkirt, .dinnerDress]
    public static let tops: Set<GarmentType> = [.dressShirt, .dinnerDress]
}

/// Upper bound on a single trip's length (inclusive). Matches `MAX_TRIP_DAYS`.
/// 366 covers a full leap year while keeping day-keyed allocations bounded.
public let maxTripDays = 366

/// Cleanliness status of a garment at the start of a given day.
public enum GarmentStatus: String, Sendable, Equatable {
    case clean
    case dirty
    case noWash = "no-wash"
}

/// A single garment in the suitcase.
public struct Garment: Equatable, Sendable {
    public var id: String
    public var type: GarmentType
    public var color: GarmentColor
    public var customName: String
    public var noWashRequired: Bool
    /// Wear count at which the garment becomes dirty. `nil` for no-wash garments.
    public var wearDaysBeforeDirty: Int?

    public init(
        id: String,
        type: GarmentType,
        color: GarmentColor,
        customName: String = "",
        noWashRequired: Bool,
        wearDaysBeforeDirty: Int?
    ) {
        self.id = id
        self.type = type
        self.color = color
        self.customName = customName
        self.noWashRequired = noWashRequired
        self.wearDaysBeforeDirty = wearDaysBeforeDirty
    }
}

/// The plan for a single calendar day: which garments are worn in each slot,
/// whether it's a laundry day, and an optional free-text location/activity note.
public struct Day: Equatable, Sendable {
    public var wornGarmentIds: [String]
    public var eveningWornGarmentIds: [String]
    public var accessoryWornGarmentIds: [String]
    public var eveningAttire: Bool
    public var accessories: Bool
    public var laundryDay: Bool
    public var locationActivity: String

    public init(
        wornGarmentIds: [String] = [],
        eveningWornGarmentIds: [String] = [],
        accessoryWornGarmentIds: [String] = [],
        eveningAttire: Bool = false,
        accessories: Bool = false,
        laundryDay: Bool = false,
        locationActivity: String = ""
    ) {
        self.wornGarmentIds = wornGarmentIds
        self.eveningWornGarmentIds = eveningWornGarmentIds
        self.accessoryWornGarmentIds = accessoryWornGarmentIds
        self.eveningAttire = eveningAttire
        self.accessories = accessories
        self.laundryDay = laundryDay
        self.locationActivity = locationActivity
    }
}

/// A complete trip: garments plus a per-date plan keyed by ISO `yyyy-MM-dd`.
public struct Trip: Equatable, Sendable {
    public var id: String
    public var name: String
    public var startDate: String
    public var endDate: String
    public var garments: [Garment]
    public var days: [String: Day]

    public init(
        id: String,
        name: String,
        startDate: String,
        endDate: String,
        garments: [Garment],
        days: [String: Day]
    ) {
        self.id = id
        self.name = name
        self.startDate = startDate
        self.endDate = endDate
        self.garments = garments
        self.days = days
    }
}
