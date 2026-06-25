import Foundation

/// Thrown when an import payload fails validation. The message mirrors the web
/// app's error text so behavior (and tests) stay in lockstep.
public struct ImportError: Error, LocalizedError, CustomStringConvertible, Equatable {
    public let message: String
    public init(_ message: String) { self.message = message }
    public var description: String { message }
    public var errorDescription: String? { message }
}

/// Validates a single garment's shape (type, color, wash rules). Port of
/// `validateGarmentShape`. Does not check `id` (callers handle that).
public func validateGarmentShape(_ garment: JSONValue, _ index: Int) throws {
    guard case .object(let g) = garment else {
        throw ImportError("Garment at index \(index) is invalid.")
    }
    guard let typeString = g["type"]?.stringValue, let type = GarmentType(rawValue: typeString) else {
        throw ImportError("Garment at index \(index) has invalid type.")
    }
    guard let colorString = g["color"]?.stringValue, GarmentColor(rawValue: colorString) != nil else {
        throw ImportError("Garment at index \(index) has invalid color.")
    }
    let noWashRequired = g["noWashRequired"]?.boolValue == true
    if type == .shoes && !noWashRequired {
        throw ImportError("Garment at index \(index) Shoes must have noWashRequired=true.")
    }
    if type == .custom && !noWashRequired {
        throw ImportError("Garment at index \(index) Custom must have noWashRequired=true.")
    }
    if !noWashRequired {
        guard let wearDays = jsToNumber(g["wearDaysBeforeDirty"]),
              wearDays.isFinite, wearDays.rounded() == wearDays, wearDays >= 1 else {
            throw ImportError("Garment at index \(index) has invalid wearDaysBeforeDirty.")
        }
    }
}

/// Validates a full import payload (schemaVersion 1) and returns the trip object.
/// Port of `validateImportPayload`. The trip-length cap is enforced *before*
/// enumerating days so an absurd date span fails fast without huge allocations.
@discardableResult
public func validateImportPayload(_ payload: JSONValue) throws -> JSONValue {
    guard case .object(let root) = payload else {
        throw ImportError("Invalid JSON payload.")
    }
    guard let schemaVersion = root["schemaVersion"]?.numberValue, schemaVersion == 1 else {
        throw ImportError("Unsupported schemaVersion. Expected 1.")
    }
    guard let tripValue = root["trip"], case .object(let trip) = tripValue else {
        throw ImportError("Payload must include a trip object.")
    }
    guard let startDate = trip["startDate"]?.stringValue, isISODate(startDate),
          let endDate = trip["endDate"]?.stringValue, isISODate(endDate) else {
        throw ImportError("Trip must include valid startDate and endDate.")
    }
    guard startDate <= endDate else {
        throw ImportError("Trip startDate cannot be after endDate.")
    }
    let spanDays = countTripDays(startDate, endDate)
    guard spanDays <= maxTripDays else {
        throw ImportError("Trip length of \(spanDays) days exceeds the maximum of \(maxTripDays) days.")
    }
    guard case .array(let garments)? = trip["garments"] else {
        throw ImportError("Trip garments must be an array.")
    }

    var validGarmentIds = Set<String>()
    var garmentTypeById: [String: GarmentType] = [:]
    for (index, garment) in garments.enumerated() {
        guard case .object(let g) = garment,
              let id = g["id"]?.stringValue,
              !id.trimmingCharacters(in: .whitespaces).isEmpty else {
            throw ImportError("Garment at index \(index) must include a valid string id.")
        }
        try validateGarmentShape(garment, index)
        validGarmentIds.insert(id)
        if let typeString = g["type"]?.stringValue, let type = GarmentType(rawValue: typeString) {
            garmentTypeById[id] = type
        }
    }

    guard case .object(let days)? = trip["days"] else {
        throw ImportError("Trip must include days object.")
    }

    for date in enumerateDates(startDate, endDate) {
        guard case .object(let day)? = days[date] else {
            throw ImportError("Missing day entry for \(date).")
        }
        guard case .array(let wornIds)? = day["wornGarmentIds"] else {
            throw ImportError("Day \(date) must have wornGarmentIds array.")
        }
        if let evening = day["eveningWornGarmentIds"], !isArray(evening) {
            throw ImportError("Day \(date) eveningWornGarmentIds must be an array when provided.")
        }
        if let accessory = day["accessoryWornGarmentIds"], !isArray(accessory) {
            throw ImportError("Day \(date) accessoryWornGarmentIds must be an array when provided.")
        }
        if let eveningAttire = day["eveningAttire"], eveningAttire.boolValue == nil {
            throw ImportError("Day \(date) eveningAttire must be a boolean when provided.")
        }
        if let accessories = day["accessories"], accessories.boolValue == nil {
            throw ImportError("Day \(date) accessories must be a boolean when provided.")
        }
        guard day["laundryDay"]?.boolValue != nil else {
            throw ImportError("Day \(date) must include laundryDay as a boolean.")
        }
        if let location = day["locationActivity"], location.stringValue == nil {
            throw ImportError("Day \(date) locationActivity must be a string when provided.")
        }

        var seenType = Set<GarmentType>()
        for entry in wornIds {
            let garmentId = entry.stringValue
            guard let garmentId, validGarmentIds.contains(garmentId) else {
                throw ImportError("Day \(date) references unknown garment ID.")
            }
            if let type = garmentTypeById[garmentId] {
                if seenType.contains(type) {
                    throw ImportError("Day \(date) assigns more than one garment for \(type.rawValue).")
                }
                seenType.insert(type)
            }
        }

        for entry in (day["eveningWornGarmentIds"]?.arrayValue ?? []) {
            let garmentId = entry.stringValue
            guard let garmentId, validGarmentIds.contains(garmentId) else {
                throw ImportError("Day \(date) evening attire references unknown garment ID.")
            }
            if let type = garmentTypeById[garmentId],
               !EveningSlotTypes.bottoms.contains(type), !EveningSlotTypes.tops.contains(type) {
                throw ImportError("Day \(date) evening attire must be tops/bottoms garments.")
            }
        }

        for entry in (day["accessoryWornGarmentIds"]?.arrayValue ?? []) {
            let garmentId = entry.stringValue
            guard let garmentId, validGarmentIds.contains(garmentId) else {
                throw ImportError("Day \(date) accessories references unknown garment ID.")
            }
            if let type = garmentTypeById[garmentId], !accessoryGarmentTypes.contains(type) {
                throw ImportError("Day \(date) accessories must be Jacket or Hats.")
            }
        }
    }

    return tripValue
}
