# EcoSpace Optimizer

An offline-first SwiftUI studio for inspecting rooms in 2D and 3D, analyzing walkway flow and window daylight, and optimizing furniture placement for flow, light, and sustainability.

## Screenshots

| Studio (2D Floorplan) | Studio (3D Scene) | Before / After Split |
| :---: | :---: | :---: |
| ![Studio 2D Light](docs/screenshots/01-studio-2d-light.png) | ![Studio 3D Light](docs/screenshots/02-studio-3d-light.png) | ![Before After Split](docs/screenshots/03-compare-split-light.png) |

| Furniture Catalog | Simulator / Non-LiDAR Fallback | Studio (Dark Mode) |
| :---: | :---: | :---: |
| ![Catalog Light](docs/screenshots/04-catalog-light.png) | ![Scan Fallback](docs/screenshots/05-scan-fallback-light.png) | ![Studio 2D Dark](docs/screenshots/06-studio-2d-dark.png) |

## What It Does

- **Instant Architectural Studio** — Opens immediately into 4 built-in room specimens (`Sunlit Studio Loft`, `Compact Home Office`, `Nordic Living Room`, `Tiny Home Micro-Suite`) so the full app works offline, on Simulator, and on non-LiDAR devices.
- **Interactive 2D Floorplan & 3D Scene** — Drag furniture on a drafting-grid floorplan with rotation-aware bounds, lock/unlock, rotate 90°, delete, undo/redo, daylight cones, door swing arcs, radiator markers, and a compact legend. Switch to a warm SceneKit 3D architectural model with orbit/zoom controls, multi-part furniture geometry, sunlight floor patches, and live collision highlighting.
- **Real Spatial Geometry Analyzer** — Computes exact rotated-footprint overlaps, wall bounds, 10 cm grid BFS walkway reachability, doorway clearance, tall-item window daylight blocking, radiator airflow clearance, eco-material ratings, vibe alignment, and deterministic annual kWh / kg CO₂ / USD savings estimates.
- **One-Tap Layout Optimizer** — Generates 3 distinct, bounded optimization proposals (`Daylight & Eco Flow`, `Open Walkway Minimalist`, `Balanced Social Hub`) while respecting locked/fixed items. Compare **Before / After / Split** with real metric deltas, apply directly to the Studio (with undo support), or save proposals to SwiftData history.
- **Eco-Rated Furniture Catalog** — 28 built-in pieces across 7 categories with search, category pills, Favorites persistence, eco ratings (1–5 leaves), custom piece creation, and one-tap **Add to Room**.
- **JSON & USDZ Import / Export** — Strictly validated JSON room serialization and real SceneKit/ModelIO `.usdz` 3D export with built-in USDZ inspection and `ShareLink` export.
- **Privacy-First AR Scanner** — Requests Camera permission only when starting a live scan on supported hardware; degrades gracefully on Simulator and non-LiDAR devices with built-in specimens, custom dimensions, JSON import, and an on-device Vision pipeline check.
- **Settings & Profiles** — Metric/Imperial unit formatting, space size & default vibe preferences, saved room management, saved proposal history, and version info (`YYYY.M.D (YYYYMMDDNN, hash)`).

## How to Build & Test

Requires Xcode 27+ (iOS 26.0+ / iOS 27 Simulator). No accounts, API keys, or third-party dependencies.

```bash
# Build for iOS Simulator
xcodebuild -project EcoSpaceOptimizer.xcodeproj -scheme EcoSpaceOptimizer -destination 'platform=iOS Simulator,name=iPhone 17' build

# Run Swift Testing unit tests (21 tests across 5 suites)
xcodebuild test -project EcoSpaceOptimizer.xcodeproj -scheme EcoSpaceOptimizer -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:EcoSpaceOptimizerTests

# Run XCTest UI smoke tests
xcodebuild test -project EcoSpaceOptimizer.xcodeproj -scheme EcoSpaceOptimizer -destination 'platform=iOS Simulator,name=iPhone 17' -only-testing:EcoSpaceOptimizerUITests
```

## Honest Strengths & Limitations

- **Strengths**: 100% offline and on-device; real deterministic geometry and 10 cm BFS circulation scoring; crisp Architectural Daylight Light & Dark UI; Swift 6 strict concurrency with `@Observable` and zero Swift compiler warnings; full local SwiftData persistence with in-memory fallback; 21/21 unit tests (mutation-checked) and 5/5 UI tests passing.
- **Limitations / Pending Physical Verification** (see [NEEDS_HUMAN.md](NEEDS_HUMAN.md)):
  - Live LiDAR `ARWorldTrackingConfiguration` mesh scanning and the physical iOS camera permission prompt have not been tested on physical hardware (Simulator/non-LiDAR fallback and denied recovery flows are verified).
  - The 3D USDZ exporter generates clean architectural geometry from dimensions and category colors rather than photorealistic textures.
  - Energy/CO₂/USD savings are transparent heuristic estimates tied to daylight/radiator clearance and material ratings, not utility-bill forecasts.

## License

MIT License — see [LICENSE.md](LICENSE.md).
