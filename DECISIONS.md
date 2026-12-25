# Architectural & Product Decisions — EcoSpace Optimizer

## 2026-12-25 — Core Product Framing
- **Core experience in 10 seconds**: Open directly into the interactive **Studio** showing a real built-in room specimen (`Sunlit Studio Loft`) with a live 2D architectural floorplan, interactive 3D view, real spatial metrics (Overall, Flow, Daylight/Eco, Vibe), and one-tap **Optimize Space** producing real before/after comparisons.
- **Offline-first & privacy-preserving**: No accounts, no API keys, no outbound networking required. All SwiftData persistence uses local-only `ModelConfiguration(cloudKitDatabase: .none)` with in-memory fallback on container init error so the app never crashes on launch.
- **Graceful AR degradation**: Camera permission is requested *only* when the user explicitly starts a live scan on supported hardware (`ARWorldTrackingConfiguration.isSupported`). On Simulator or non-LiDAR devices, the Scan tab presents an architectural fallback linking straight to room specimens, dimension-based room creation, JSON/USDZ import, and on-device Vision detection testing.

## 2026-12-25 — Architecture & Concurrency
- **Swift 6.4 strict concurrency & `@Observable`**: Migrate ViewModels and observable services (`RoomStudioStore`, `FurnitureCatalog`, `ARScannerViewModel`, `ModelViewerViewModel`, `FurnitureDetectionService`) to `@Observable @MainActor`.
- **Pure `Sendable` core engine**: Separate SwiftData `@Model` classes (`RoomLayout`, `LayoutSuggestion`, `UserProfile`, `UserFurnitureItem`) from pure value-type `RoomSnapshot`, `SpatialAnalyzer`, `LayoutOptimizerEngine`, `RoomSerializer`, and `USDZRoomExporter`. This enables fast, deterministic unit tests, safe undo/redo snapshots, clean JSON serialization, and off-main-actor optimization.
- **Rotation-aware geometry**: Use rotated bounding extents for collision detection, wall clamping, and 10 cm grid rasterization so angled or rotated furniture behaves accurately.
- **Xcode 27 JSON project format**: Keep `EcoSpaceOptimizer.xcodeproj/project.xcproj` as source of truth, canonicalized with `xcprojformatter --update`. Use `xcodeproj` CLI for build setting changes. Folder-synced groups include new files automatically.

## 2026-12-25 — 3D Rendering Strategy
- **SceneKit `SCNView` for interactive Room 3D & USDZ viewing**: Renders reliably with crisp shadows, PBR-style warm architectural materials, and orbit camera controls on both iOS Simulator and physical devices, avoiding blank/black `ARView` simulator rendering.
- **ModelIO `MDLAsset` for real `.usdz` export**: Generates valid, spec-compliant `.usdz` archives containing floor, walls, windows, and color-coded furniture geometry that open cleanly in QuickLook, Reality Converter, and Preview.

## 2026-12-25 — Visual Identity
- **Architectural Daylight direction**: Warm sunlit parchment (`#F7F4EE`) in light mode, deep graphite slate (`#141618`) in dark mode, forest sage botanical accent (`#2D6A4F` light / `#52B788` dark), and terracotta highlight (`#C96A3B` / `#E08657`). Crisp hairlines and monospaced tabular metrics over rounded-card soup or generic AI gradients.
