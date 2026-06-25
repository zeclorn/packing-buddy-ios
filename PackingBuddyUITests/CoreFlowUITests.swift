import XCTest

/// End-to-end UI coverage for the core loop. Each test runs against a clean
/// in-memory store (`-uiTesting`) so runs are deterministic and never touch real
/// data; flows that need existing data also pass `-seedSample`.
final class CoreFlowUITests: XCTestCase {
    private var app: XCUIApplication!

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
        app = XCUIApplication()
    }

    // MARK: Helpers

    /// Finds an element by accessibility identifier regardless of its concrete
    /// type (SwiftUI renders buttons / cells / toggles differently).
    private func element(_ id: String) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: id).firstMatch
    }

    @discardableResult
    private func waitTap(_ id: String, timeout: TimeInterval = 8) -> Bool {
        let el = element(id)
        guard el.waitForExistence(timeout: timeout) else {
            XCTFail("Element '\(id)' never appeared")
            return false
        }
        el.tap()
        return true
    }

    private func snapshot(_ name: String) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    // MARK: Tests

    /// Empty state → create a trip → the new trip appears in the list.
    func testCreateTripFromEmptyState() {
        app.launchArguments = ["-uiTesting"]
        app.launch()

        XCTAssertTrue(app.staticTexts["No Trips"].waitForExistence(timeout: 10),
                      "Empty state should show when there are no trips")

        waitTap("addTrip")

        XCTAssertTrue(app.staticTexts["New Trip"].waitForExistence(timeout: 5),
                      "A newly created trip should appear in the list")
        snapshot("01-trip-created")
    }

    /// Open the seeded trip's suitcase, add a garment, and see it listed.
    func testAddGarmentToSuitcase() {
        app.launchArguments = ["-uiTesting", "-seedSample"]
        app.launch()

        waitTap("tripRow")
        waitTap("suitcaseLink")

        XCTAssertTrue(app.staticTexts["White Socks"].waitForExistence(timeout: 5),
                      "Seeded garments should be visible in the suitcase")

        waitTap("addGarment")
        // The add form defaults to a Black pair of Socks; just save it.
        waitTap("saveGarment")

        XCTAssertTrue(app.staticTexts["Black Socks"].waitForExistence(timeout: 5),
                      "The newly added garment should appear in the suitcase")
        snapshot("02-suitcase-after-add")
    }

    /// Open a day in the planner, flip the laundry-day toggle, and dismiss.
    func testPlanDayToggleLaundry() {
        app.launchArguments = ["-uiTesting", "-seedSample"]
        app.launch()

        waitTap("tripRow")
        waitTap("planDaysLink")
        waitTap("dayRow")

        let laundry = element("laundryToggle")
        XCTAssertTrue(laundry.waitForExistence(timeout: 5), "The Plan Day sheet should show a laundry toggle")
        snapshot("03-plan-day")
        laundry.tap()

        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()
    }

    /// The entire-trip export control is reachable from a trip's detail screen.
    func testExportControlIsPresent() {
        app.launchArguments = ["-uiTesting", "-seedSample"]
        app.launch()

        waitTap("tripRow")
        XCTAssertTrue(element("exportTrip").waitForExistence(timeout: 5),
                      "Trip detail should offer a JSON export action")
    }
}
