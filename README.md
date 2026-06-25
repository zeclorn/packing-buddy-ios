<div align="center">
  <img src="docs/screenshots/icon.png" width="120" alt="Packing Buddy icon" />
  <h1>Packing Buddy for iOS</h1>
  <p><em>Plan exactly what to pack — model your garments, wear limits, and daily outfits, and never overpack again.</em></p>
  <p>
    <img alt="Platforms" src="https://img.shields.io/badge/platforms-iPhone%20%C2%B7%20iPad%20%C2%B7%20Mac-blue" />
    <img alt="Swift" src="https://img.shields.io/badge/Swift-6-orange" />
    <img alt="SwiftUI" src="https://img.shields.io/badge/SwiftUI%20%2B%20SwiftData-17%2B-green" />
    <img alt="Tests" src="https://img.shields.io/badge/tests-113%20unit%20%2B%204%20UI-success" />
  </p>
</div>

A native SwiftUI rebuild of the [Packing Buddy web app](https://github.com/zeclorn/packingbuddy).
You build a "suitcase" of garments, plan each day of a trip by assigning outfits, and the app
tracks cleanliness — flagging when something would be worn past its wear limit and accounting for
laundry days. Trips persist on-device and move between the web app and iOS as JSON.

<div align="center">
  <img src="docs/screenshots/trips.png" width="240" alt="Trips list" />
  &nbsp;&nbsp;
  <img src="docs/screenshots/plan-day.png" width="240" alt="Plan a day" />
</div>

<div align="center">
  <img src="docs/screenshots/ipad-split.png" width="560" alt="iPad split view" />
</div>

## Features

- **Trips** — create, edit, delete, and import/export trips.
- **Suitcase** — add garments by type (16 types), color (16-color palette), and wear limit, with
  bulk quantity creation; Shoes and Custom items are automatically no-wash.
- **Day planner** — assign one garment per slot (daytime, evening attire, accessories), toggle
  laundry days, and note a location/activity for each day.
- **Cleanliness engine** — a running wear count derives each garment's clean / dirty / no-wash
  status per day; laundry days reset unworn washables; days that wear a garment past its limit are
  flagged.
- **Web interoperability** — import and export the web app's `schemaVersion: 1` JSON, so trips move
  freely between platforms.
- **Universal** — one codebase for iPhone, iPad (two-column split view), and Mac (Catalyst).
- **iCloud-ready** — the SwiftData models are CloudKit-safe, so sync can be enabled without a
  migration.

## Architecture

The project mirrors the web app's separation of pure logic (`logic.js`) from UI (`app.js`) with two
layers:

### `PackingBuddyCore` — the domain (pure Swift package, no UI)

A UI-free, dependency-free Swift package that is the canonical source of truth for the rules, and is
fully buildable and testable from the command line (`swift test`). It is a faithful port of the web
app's `logic.js`:

| File | Responsibility |
| --- | --- |
| `Model.swift` | `GarmentType` / `GarmentColor` / `Garment` / `Day` / `Trip` value types and constants |
| `Dates.swift` | Timezone-free civil-date math (exact trip-day counting, no DST drift) |
| `Engine.swift` | The wear/laundry rules engine (`computeDayStates`, `computeDayValidation`) |
| `ImportValidation.swift` | Defensive `schemaVersion: 1` validation, error-for-error with the web app |
| `Normalize.swift` | Defaults + backward-compat migrations (e.g. Jacket/Hat → accessory slot) |
| `Export.swift` / `ImportParsing.swift` | Web-compatible JSON serialization and import dispatch |
| `JSONValue.swift` | A lenient JSON tree that reproduces the JS validator's missing/null/wrong-type checks |

### `PackingBuddy` — the app (SwiftUI + SwiftData)

The SwiftUI app persists trips with SwiftData and renders the engine's output. The rules engine
always runs on **immutable value snapshots** (`TripModel.snapshot()`), never on live `@Model`
objects — keeping all logic pure and testable.

```
SwiftData @Model  ──snapshot()──▶  PackingBuddyCore value types  ──▶  rules engine  ──▶  SwiftUI views
```

## Web interoperability, verified both ways

Because the rules were ported from the web app, the port is checked against the **real `logic.js`**
(run under Node), not just a re-implementation:

- A trip exported from iOS is **accepted** by the web app's own `validateImportPayload`.
- A trip exported from the web app — including its `normalizeTrip` migrations — **parses correctly**
  in Swift.

This is backed by a full `export → JSON bytes → import` round-trip test in the suite.

## Testing

- **113 unit tests** in `PackingBuddyCore` (Swift Testing), ported from the web app's Vitest suite to
  guarantee parity for the wear/laundry rules, validation, normalization, and JSON interop.
- **4 XCUITests** driving the core flows on a simulator (create trip → build suitcase → plan day →
  export), each capturing a screenshot.

```bash
# Domain logic (fast, no Xcode needed)
cd PackingBuddyCore && swift test

# App + UI tests
xcodegen generate
xcodebuild -project PackingBuddy.xcodeproj -scheme PackingBuddy \
  -destination 'platform=iOS Simulator,name=iPhone 17' test
```

## Getting started

Requirements: **Xcode 17+**, plus [XcodeGen](https://github.com/yonaskolb/XcodeGen)
(`brew install xcodegen`).

```bash
git clone https://github.com/zeclorn/packing-buddy-ios.git
cd packing-buddy-ios
xcodegen generate        # the .xcodeproj is generated from project.yml (and gitignored)
open PackingBuddy.xcodeproj
```

Pick a simulator and Run. To run on a physical device, set your signing team under
**Signing & Capabilities** first.

> The Xcode project is defined in [`project.yml`](project.yml) and generated by XcodeGen, so the
> `.xcodeproj` is never committed. The app icon is likewise generated from source by
> [`tools/IconGenerator.swift`](tools/IconGenerator.swift).

## Roadmap

- [ ] **CloudKit sync** across devices (models are already CloudKit-safe)
- [ ] Month / week **calendar view**
- [ ] **Drag-and-drop** garment assignment
- [ ] "Fit Check" outfit preview
- [ ] Printable / PDF trip report
- [ ] Home-screen widgets

## License

[MIT](LICENSE) — same as the original web app.
