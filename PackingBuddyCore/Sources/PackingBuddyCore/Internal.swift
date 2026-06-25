import Foundation

// Small shared helpers used by the validation, normalization, and engine ports.

/// Order-preserving de-duplication, matching `Array.from(new Set(...))` in JS.
func orderedUnique(_ ids: [String]) -> [String] {
    var seen = Set<String>()
    var result: [String] = []
    for id in ids where seen.insert(id).inserted {
        result.append(id)
    }
    return result
}

/// Emulates JavaScript's `Number(x)` coercion for the value shapes that can reach
/// `wearDaysBeforeDirty`. Returns `nil` for values that coerce to `NaN`
/// (`undefined`, non-numeric strings), so callers can reject them.
func jsToNumber(_ value: JSONValue?) -> Double? {
    guard let value else { return nil }
    switch value {
    case .number(let n): return n
    case .bool(let b): return b ? 1 : 0
    case .null: return 0
    case .string(let s):
        let trimmed = s.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty { return 0 }
        return Double(trimmed)
    default:
        return nil
    }
}

/// True iff the JSON value is an array (used to mirror `Array.isArray` checks).
func isArray(_ value: JSONValue) -> Bool {
    if case .array = value { return true }
    return false
}
