import Foundation

/// Converts a raw (validated) trip JSON object into the strongly-typed `Trip`
/// model, applying the same defaults and backward-compat migrations as the web
/// app's `normalizeTrip`:
///  - Shoes/Custom are forced no-wash; no-wash garments get a `nil` wear limit.
///  - Jacket/Hats stored in `wornGarmentIds` are migrated to the accessory slot.
///  - Custom garments are stripped from the day/evening assignment slots.
///  - Day id/slot arrays are de-duplicated and missing days are filled in.
public func normalizeTrip(_ rawTrip: JSONValue) -> Trip {
    let raw = rawTrip.objectValue ?? [:]
    let startDate = raw["startDate"]?.stringValue ?? ""
    let endDate = raw["endDate"]?.stringValue ?? ""

    var garments: [Garment] = []
    var garmentsById: [String: Garment] = [:]
    for rawGarment in (raw["garments"]?.arrayValue ?? []) {
        guard let g = rawGarment.objectValue,
              let typeString = g["type"]?.stringValue, let type = GarmentType(rawValue: typeString),
              let colorString = g["color"]?.stringValue, let color = GarmentColor(rawValue: colorString)
        else { continue }

        let id = nonEmpty(g["id"]?.stringValue) ?? makeID()
        let noWashRequired: Bool = (type == .shoes || type == .custom)
            ? true
            : (g["noWashRequired"]?.boolValue == true)
        let wearDaysBeforeDirty: Int?
        if type == .shoes || type == .custom || g["noWashRequired"]?.boolValue == true {
            wearDaysBeforeDirty = nil
        } else {
            wearDaysBeforeDirty = jsToNumber(g["wearDaysBeforeDirty"]).map { Int($0) }
        }

        let garment = Garment(
            id: id,
            type: type,
            color: color,
            customName: g["customName"]?.stringValue ?? "",
            noWashRequired: noWashRequired,
            wearDaysBeforeDirty: wearDaysBeforeDirty
        )
        garments.append(garment)
        garmentsById[id] = garment
    }

    var days: [String: Day] = [:]
    let rawDays = raw["days"]?.objectValue ?? [:]
    for date in enumerateDates(startDate, endDate) {
        let dayObject = rawDays[date]?.objectValue

        let wornIds = stringIds(dayObject?["wornGarmentIds"])
        var accessoryIds = stringIds(dayObject?["accessoryWornGarmentIds"])

        // Backward compat: older exports could store Jacket/Hats in the regular
        // day slot, and Custom garments anywhere. Migrate / strip accordingly.
        var migratedWorn: [String] = []
        for garmentId in wornIds {
            if let garment = garmentsById[garmentId], garment.type == .custom { continue }
            if let garment = garmentsById[garmentId], accessoryGarmentTypes.contains(garment.type) {
                accessoryIds.append(garmentId)
                continue
            }
            migratedWorn.append(garmentId)
        }

        let eveningIds = stringIds(dayObject?["eveningWornGarmentIds"])
        let sanitizedEvening = eveningIds.filter { garmentsById[$0].map { $0.type != .custom } ?? false }
        let sanitizedAccessory = accessoryIds.filter { garmentsById[$0].map { $0.type != .custom } ?? false }

        days[date] = Day(
            wornGarmentIds: orderedUnique(migratedWorn),
            eveningWornGarmentIds: orderedUnique(sanitizedEvening),
            accessoryWornGarmentIds: orderedUnique(sanitizedAccessory),
            eveningAttire: (dayObject?["eveningAttire"]?.boolValue == true) || !sanitizedEvening.isEmpty,
            accessories: (dayObject?["accessories"]?.boolValue == true) || !sanitizedAccessory.isEmpty,
            laundryDay: dayObject?["laundryDay"]?.boolValue == true,
            locationActivity: dayObject?["locationActivity"]?.stringValue ?? ""
        )
    }

    return Trip(
        id: nonEmpty(raw["id"]?.stringValue) ?? makeID(),
        name: raw["name"]?.stringValue ?? "",
        startDate: startDate,
        endDate: endDate,
        garments: garments,
        days: days
    )
}

/// Returns the string ids in a JSON array slot, dropping empties (matches the
/// `filter(Boolean)` step in the web normalizer).
private func stringIds(_ value: JSONValue?) -> [String] {
    (value?.arrayValue ?? []).compactMap { $0.stringValue }.filter { !$0.isEmpty }
}

private func nonEmpty(_ value: String?) -> String? {
    guard let value, !value.isEmpty else { return nil }
    return value
}
