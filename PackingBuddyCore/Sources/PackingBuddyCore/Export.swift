import Foundation

// Serialization of the typed domain model into the web app's schemaVersion-1 JSON
// shapes, so trips/suitcases exported from iOS import cleanly into the web app
// (and vice-versa). Mirrors `exportTripData` in app.js.

public extension Garment {
    /// The JSON object for this garment, matching the web app's garment shape.
    func toJSON() -> JSONValue {
        .object([
            "id": .string(id),
            "type": .string(type.rawValue),
            "color": .string(color.rawValue),
            "customName": .string(customName),
            "noWashRequired": .bool(noWashRequired),
            "wearDaysBeforeDirty": wearDaysBeforeDirty.map { .number(Double($0)) } ?? .null
        ])
    }
}

public extension Day {
    /// The JSON object for this day, matching the web app's day shape.
    func toJSON() -> JSONValue {
        .object([
            "wornGarmentIds": .array(wornGarmentIds.map { .string($0) }),
            "eveningWornGarmentIds": .array(eveningWornGarmentIds.map { .string($0) }),
            "accessoryWornGarmentIds": .array(accessoryWornGarmentIds.map { .string($0) }),
            "eveningAttire": .bool(eveningAttire),
            "accessories": .bool(accessories),
            "laundryDay": .bool(laundryDay),
            "locationActivity": .string(locationActivity)
        ])
    }
}

public extension Trip {
    /// The bare `trip` JSON object (without the export envelope).
    func toJSON() -> JSONValue {
        var days: [String: JSONValue] = [:]
        for (date, day) in self.days {
            days[date] = day.toJSON()
        }
        return .object([
            "id": .string(id),
            "name": .string(name),
            "startDate": .string(startDate),
            "endDate": .string(endDate),
            "garments": .array(garments.map { $0.toJSON() }),
            "days": .object(days)
        ])
    }

    /// The full entire-trip export payload: `{ schemaVersion, exportType, trip }`.
    func entireTripExportPayload() -> JSONValue {
        .object([
            "schemaVersion": .number(1),
            "exportType": .string("entire-trip"),
            "trip": toJSON()
        ])
    }

    /// The suitcase-only export payload: `{ schemaVersion, exportType, suitcase }`.
    func suitcaseExportPayload() -> JSONValue {
        .object([
            "schemaVersion": .number(1),
            "exportType": .string("suitcase-only"),
            "suitcase": .object(["garments": .array(garments.map { $0.toJSON() })])
        ])
    }

    /// Suggested filename for an entire-trip export (matches the web app).
    var entireTripExportFilename: String {
        "packing-buddy-trip-\(startDate)-to-\(endDate).json"
    }

    /// Suggested filename for a suitcase-only export (matches the web app).
    var suitcaseExportFilename: String {
        "packing-buddy-suitcase-\(startDate)-to-\(endDate).json"
    }
}
