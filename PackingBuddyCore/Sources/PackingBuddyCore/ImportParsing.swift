import Foundation

// Top-level import dispatch — port of `parseImportPayload` / `validateSuitcasePayload`
// from app.js. Distinguishes an entire-trip export from a suitcase-only export and
// returns strongly-typed results ready to persist.

/// The outcome of parsing an import payload.
public enum ImportResult: Equatable, Sendable {
    /// A full trip (validated + normalized), ready to upsert.
    case trip(Trip)
    /// A suitcase-only list of garments, ready to merge into a trip.
    case suitcase([Garment])
}

/// Parses and validates an import payload, returning either a normalized trip or
/// a list of suitcase garments. Throws `ImportError` with web-matching messages.
public func parseImportPayload(_ payload: JSONValue) throws -> ImportResult {
    guard case .object(let root) = payload else {
        throw ImportError("Invalid JSON payload.")
    }
    guard root["schemaVersion"]?.numberValue == 1 else {
        throw ImportError("Unsupported schemaVersion. Expected 1.")
    }
    if root["trip"] != nil {
        let tripJSON = try validateImportPayload(payload)
        return .trip(normalizeTrip(tripJSON))
    }
    if root["suitcase"] != nil {
        return .suitcase(try validateSuitcasePayload(payload))
    }
    throw ImportError("Import must include either trip or suitcase data.")
}

/// Validates and normalizes a suitcase-only payload's garments. Port of
/// `validateSuitcasePayload`: every garment's shape is checked, then ids /
/// customName are defaulted and the wear limit is resolved.
public func validateSuitcasePayload(_ payload: JSONValue) throws -> [Garment] {
    guard case .object(let suitcase)? = payload["suitcase"] else {
        throw ImportError("Suitcase export must include suitcase object.")
    }
    guard case .array(let rawGarments)? = suitcase["garments"] else {
        throw ImportError("Suitcase garments must be an array.")
    }

    for (index, garment) in rawGarments.enumerated() {
        try validateGarmentShape(garment, index)
    }

    return rawGarments.map { rawGarment in
        let g = rawGarment.objectValue ?? [:]
        let type = GarmentType(rawValue: g["type"]?.stringValue ?? "") ?? .custom
        let color = GarmentColor(rawValue: g["color"]?.stringValue ?? "") ?? .black
        let noWashRequired = g["noWashRequired"]?.boolValue == true
        return Garment(
            id: g["id"]?.stringValue.flatMap { $0.isEmpty ? nil : $0 } ?? makeID(),
            type: type,
            color: color,
            customName: g["customName"]?.stringValue ?? "",
            noWashRequired: noWashRequired,
            wearDaysBeforeDirty: noWashRequired ? nil : jsToNumber(g["wearDaysBeforeDirty"]).map { Int($0) }
        )
    }
}
