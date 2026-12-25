# Design System — EcoSpace Optimizer

## Product Feeling & Signature Moment
**Feeling**: Calm, sunlit architectural studio — drafting table precision paired with warm Scandinavian daylight materials. Never generic purple-blue AI gradients, glowing orbs, or cluttered rounded-card soup.

**Signature Moment**: Opening the app straight into the **Sunlit Studio Loft** interactive 2D architectural floorplan (with warm window daylight cones, door swing arcs, live walkway corridors, and furniture footprints). Toggling to 3D orbits smoothly around the furnished room. Tapping **Optimize Space** produces 3 genuinely better arrangements; inspecting one reveals an animated Before / After floorplan comparison with real walkway clearance, daylight score, CO₂/kWh savings, and vibe alignment telemetry.

## Visual Direction Explorations
Three distinct visual directions were rendered and compared under `docs/design-explorations/`:

1. **Blueprint Drafting** (`01-blueprint-drafting.png`) — Classic deep-navy `#0D2137` ground with cyan `#5EC8E5` technical grid lines and monospaced white drafting type. *Verdict*: High legibility and unmistakably spatial, but visually cold and fatiguing for a warm sustainable home app.
2. **Architectural Daylight** (`02-architectural-daylight.png`) — **Selected**. Warm sunlit parchment `#F7F4EE` light / deep graphite slate `#141618` dark, forest sage botanical accent `#2D6A4F` / `#52B788`, terracotta spatial highlights `#C96A3B` / `#E08657`, hairline drafting rules, amber daylight beams, and tabular monospaced metrics. *Verdict*: Distinctly architectural, calming, sustainable, high-contrast in both Light and Dark appearances, and immediately communicates room design within 1 second.
3. **Nordic Minimal Mono** (`03-nordic-minimal-mono.png`) — Pure gallery white/black with stark borders and zero chromatic accent. *Verdict*: Clean and restrained, but sacrifices eco identity and instant visual differentiation between daylight cones, walkway corridors, and furniture categories.

## Color Tokens

| Role | Light | Dark | Usage |
| --- | --- | --- | --- |
| `canvas` | `#F7F4EE` | `#141618` | Primary window/tab backdrop |
| `surface` | `#FFFFFF` | `#1E2124` | Sheets, floorplan mat, elevated panels |
| `surfaceSubtle` | `#EFECE5` | `#25292E` | Control tracks, metric chips, subtle wells |
| `ink` | `#1C1E21` | `#F2F0EB` | Primary text, structural walls |
| `inkSecondary` | `#5C6058` | `#A4A89F` | Subtitles, dimensions, metadata |
| `rule` | `#DDD8CE` | `#343940` | Hairline borders, drafting grid |
| `sage` (Accent) | `#2D6A4F` | `#52B788` | Primary actions, eco ratings, optimal score |
| `sageSoft` | `#E3EEE8` | `#1E352B` | Active chip fill, reachable floor wash |
| `terracotta` | `#C96A3B` | `#E08657` | Warnings, collisions, radiators, delta emphasis |
| `daylight` | `#E9B949` | `#D4A33A` | Window sunlight cones, daylight score |
| `blueprint` | `#3A6EA5` | `#6BA1DB` | Doors, circulation vectors, outlets |

## Typography
- **Display & Headings**: System SF Pro (`Rounded` avoided; crisp `.default` architectural sans), `.semibold` / `.bold` with slight negative tracking on titles.
- **Spatial Metrics & Dimensions**: `.monospacedDigit()` (`.fontDesign(.monospaced)` for ruler ticks and floorplan labels) so live updates never jitter horizontally.
- **Hierarchy**: Screen title `.title2.bold()`, section headers uppercase `.caption.weight(.semibold)` with subtle letter spacing (`0.8pt`), body `.subheadline` / `.body`, supporting metadata `.caption`.

## Motion, Haptics & Accessibility
- **Motion**: Crisp physical springs (`.spring(response: 0.38, dampingFraction: 0.84)`) when switching 2D/3D, toggling Before/After comparison, or snapping furniture rotations. Always gated with `@Environment(\.accessibilityReduceMotion)` — cross-fade or immediate swap when Reduce Motion is enabled.
- **Haptics**: SwiftUI `.sensoryFeedback` on optimization complete (`.success`), furniture snap/rotate (`.impact(flexibility: .soft)`), layout applied (`.success`), and collision warning (`.warning`).
- **Accessibility**:
  - Every floorplan item, metric pill, toolbar button, and catalog card has clear VoiceOver `accessibilityLabel` and `accessibilityValue`.
  - Dynamic Type supported across all lists, sheets, cards, and headers.
  - Minimum 44×44 pt hit targets on interactive controls.
  - WCAG AA contrast maintained in both Light and Dark appearances.

## App Icon
A geometric architectural isometric room corner floating on a warm parchment-to-sage-tinted background (`#F3EFE7`), with a sunlit amber beam entering through a crisp vertical window frame, a deep slate drafting floor grid, and a stylized forest-sage sofa/leaf footprint centered inside. Clean vector geometry with zero text clutter. Installed at `EcoSpaceOptimizer/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png` and mirrored at `docs/assets/AppIcon-1024.png`.
