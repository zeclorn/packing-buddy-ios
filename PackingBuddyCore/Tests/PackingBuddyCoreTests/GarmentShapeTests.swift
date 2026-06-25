import Testing
@testable import PackingBuddyCore

@Suite("validateGarmentShape")
struct GarmentShapeTests {
    @Test func acceptsValidShoes() {
        #expect(captureError { try validateGarmentShape(jsonShoes(), 0) } == nil)
    }

    @Test func acceptsWashableWithWearDays() {
        #expect(captureError { try validateGarmentShape(jsonSocks("s", wearDays: 2), 0) } == nil)
    }

    @Test func acceptsCustomWithNoWash() {
        let custom: JSONValue = ["id": "c1", "type": "Custom", "color": "Black", "noWashRequired": true]
        #expect(captureError { try validateGarmentShape(custom, 0) } == nil)
    }

    @Test func throwsForNullGarment() {
        #expect(expectThrows("is invalid") { try validateGarmentShape(.null, 0) })
    }

    @Test func throwsForUnknownType() {
        let g: JSONValue = ["type": "Swimsuit", "color": "Black", "noWashRequired": true]
        #expect(expectThrows("invalid type") { try validateGarmentShape(g, 0) })
    }

    @Test func throwsForUnknownColor() {
        let g: JSONValue = ["type": "Shoes", "color": "Magenta", "noWashRequired": true]
        #expect(expectThrows("invalid color") { try validateGarmentShape(g, 0) })
    }

    @Test func throwsWhenShoesMissingNoWash() {
        let g: JSONValue = ["type": "Shoes", "color": "Black", "noWashRequired": false]
        #expect(expectThrows("noWashRequired=true") { try validateGarmentShape(g, 0) })
    }

    @Test func throwsWhenCustomMissingNoWash() {
        let g: JSONValue = ["type": "Custom", "color": "Black", "noWashRequired": false]
        #expect(expectThrows("noWashRequired=true") { try validateGarmentShape(g, 0) })
    }

    @Test func throwsWhenWearDaysIsZero() {
        let g: JSONValue = ["type": "Socks", "color": "White", "noWashRequired": false, "wearDaysBeforeDirty": 0]
        #expect(expectThrows("invalid wearDaysBeforeDirty") { try validateGarmentShape(g, 0) })
    }

    @Test func throwsWhenWearDaysIsFloat() {
        let g: JSONValue = ["type": "Socks", "color": "White", "noWashRequired": false, "wearDaysBeforeDirty": 1.5]
        #expect(expectThrows("invalid wearDaysBeforeDirty") { try validateGarmentShape(g, 0) })
    }

    @Test func throwsWhenWearDaysIsNonNumericString() {
        let g: JSONValue = ["type": "Socks", "color": "White", "noWashRequired": false, "wearDaysBeforeDirty": "many"]
        #expect(expectThrows("invalid wearDaysBeforeDirty") { try validateGarmentShape(g, 0) })
    }

    @Test func includesIndexInMessage() {
        let g: JSONValue = ["type": "Swimsuit", "color": "Black", "noWashRequired": true]
        #expect(expectThrows("index 3") { try validateGarmentShape(g, 3) })
    }
}
