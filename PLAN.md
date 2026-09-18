# Development Plan - EcoSpace Optimizer

## Overview
This plan provides a granular, trackable roadmap for developing EcoSpace Optimizer. Each task is designed to be self-contained and resumable, with clear deliverables and dependencies.

## Definition of Done

### Code Quality Standards
- **Follow up-to-date Swift/SwiftUI standards (v6.2)** including Apple's Human Interface Guidelines (HIG) and SwiftUI best practices
- **Apply SOLID design patterns** as appropriate (Single Responsibility, Open-Closed, Liskov Substitution, Interface Segregation, Dependency Inversion) and other modern design principles as suitable for our application
- **Prefer small, concise files** over larger, multi-purpose files; follow the Single Responsibility Principle (SRP)
- **Zero errors or warnings** - build the project after each step to ensure clean compilation

### Testing Requirements
- **Create and run unit tests** for each phase; tests should be complete and comprehensive
- **All tests must pass** before considering a task complete
- Use Swift Testing framework with `@Test` and descriptive assertions with `#expect()`
- Cover edge cases, error conditions, and happy path scenarios

### Development Workflow
- **Mainline development** - work directly on main branch, no feature branches
- **Clean build + passing tests** = commit-ready code
- **Commit frequently** with descriptive messages following conventional commit format
- **Push each commit** to origin immediately after committing

### Task Completion Criteria
- [ ] Code compiles without errors or warnings
- [ ] Unit tests created and passing (if applicable)
- [ ] Code follows AGENTS.md style guidelines
- [ ] SOLID, SRP, and other modern design patterns should be applied appropriately
- [ ] SwiftUI HIG compliance maintained
- [ ] Functionality tested on target platforms
- [ ] No TODO comments or placeholder code remaining
- [ ] Documentation updated if public APIs changed

## Phase 1: Foundation and Prototyping (Weeks 1-4)
**Progress: [20/20] tasks completed**

### 1.1 Project Setup & Architecture
- [x] Create multiplatform Xcode project with iOS 17+, iPadOS 17+, macOS 14+ targets
- [x] Configure ARKit/RealityKit entitlements and capabilities (camera usage description needed in Xcode project settings)
- [x] Set up Core Data stack with CloudKit sync
- [x] Create basic MVVM folder structure (Models, Views, ViewModels)
- [x] Initialize Swift Package Manager dependencies (if any)

### 1.2 Basic AR Scanner Foundation
- [x] Create ARScannerView with ARView container
- [x] Implement ARWorldTrackingConfiguration with scene reconstruction
- [x] Add camera permission handling and error states
- [x] Create progress HUD overlay for scan feedback
- [x] Add basic mesh capture and USDZ export functionality

### 1.3 3D Model Viewer
- [x] Build ModelViewer SwiftUI view with RealityView
- [x] Implement gesture recognizers (rotation, pinch, pan)
- [x] Add model loading from USDZ files
- [x] Create basic lighting and camera controls
- [x] Add model info display (file size, dimensions)

### 1.4 Core ML Object Detection
- [x] Train basic furniture detection model using Create ML
- [x] Integrate Vision framework for VNRecognizeObjectsRequest
- [x] Create FurnitureDetectionService class
- [x] Add detected object overlays in AR view
- [x] Implement confidence threshold filtering

## Phase 2: Core Optimization Engine (Weeks 5-8)
**Progress: [15/20] tasks completed**

### 2.1 Layout Optimization Algorithm
- [x] Create RoomLayout model with furniture positions
- [x] Implement basic force-directed layout algorithm
- [x] Add pathfinding for walkway optimization
- [x] Create LayoutOptimizer service class
- [x] Add vibe-based weighting system

### 2.2 Furniture Catalog
- [x] Design FurnitureItem model with dimensions and properties
- [x] Create JSON-based catalog data structure
- [x] Build FurnitureBrowser SwiftUI view
- [x] Add search and filtering capabilities
- [x] Implement catalog persistence

### 2.3 AR Furniture Placement
- [x] Extend ARView for furniture placement mode
- [x] Implement raycasting for surface detection
- [x] Add Entity attachment and physics bodies
- [x] Create drag-and-drop interaction system
- [x] Add collision detection and snapping

### 2.4 Layout Suggestions UI
- [x] Build SuggestionsList view with layout previews
- [x] Create LayoutSuggestion model with before/after states
- [x] Add suggestion comparison interface
- [ ] Implement suggestion saving and loading
- [ ] Add export functionality for suggestions

## Phase 3: Eco-Audit Integration (Weeks 9-12)
**Progress: [0/20] tasks completed**

### 3.1 Energy Analysis Engine
- [ ] Create EnergyAnalyzer service with Core ML model
- [ ] Implement window/light analysis algorithms
- [ ] Add room scoring system (1-100 eco-vibe score)
- [ ] Create energy simulation based on layout
- [ ] Add carbon footprint calculations

### 3.2 Utility Bill Processing
- [ ] Build DocumentPicker integration for PDF/image upload
- [ ] Implement Vision OCR for bill text extraction
- [ ] Create BillParser service with data validation
- [ ] Add bill trend analysis and visualization
- [ ] Integrate with energy scoring system

### 3.3 Recommendations System
- [ ] Create Recommendation model with action items
- [ ] Build recommendations UI with expandable cards
- [ ] Link recommendations to specific layout changes
- [ ] Add AR visualization for recommendation previews
- [ ] Implement recommendation tracking and completion

### 3.4 Sunlight Simulation
- [ ] Integrate CLLocation for device orientation
- [ ] Create solar path calculation algorithms
- [ ] Add time-based lighting simulation
- [ ] Implement particle effects for light rays
- [ ] Add sunlight optimization suggestions

## Phase 4: Community & Polish (Weeks 13-16)
**Progress: [0/10] tasks completed**

### 4.1 Advanced Analytics
- [ ] Create progress tracking with TimelineView
- [ ] Add change detection for before/after comparisons
- [ ] Implement ROI calculations for improvements
- [ ] Build customizable analytics dashboard
- [ ] Add export functionality for reports

### 4.2 Testing & Deployment
- [ ] Create UI test automation
- [ ] Perform accessibility audits
- [ ] Optimize app size and performance
- [ ] Prepare App Store submission materials

## Phase 5: Optional items
**Progress: [0/30] tasks completed**

### 5.1 Home Templates 
- [ ] Create pre-built layout templates
- [ ] Add template customization options
- [ ] Implement vertical storage optimization
- [ ] Add template preview in AR
- [ ] Create template management interface

### 5.2 User Profile & Onboarding 
- [ ] Create UserProfile model with Codable conformance
- [ ] Build onboarding quiz SwiftUI views (space size, vibe preferences, goals)
- [ ] Implement UserDefaults/Core Data persistence for profile
- [ ] Add profile editing view with form validation
- [ ] Create @AppStorage property wrapper extensions

### 5.3 Sharing & Collaboration
- [ ] Implement CloudKit sharing for 3D models
- [ ] Add ShareSheet integration for exports
- [ ] Create iMessage extension for AR previews
- [ ] Build community gallery with anonymous uploads
- [ ] Add real-time collaboration features

### 5.4 Gamification Layer
- [ ] Create PointsSystem with badge definitions
- [ ] Add daily challenges and streak tracking
- [ ] Implement photo check-in verification
- [ ] Build achievements UI with animations
- [ ] Add NotificationCenter integration for reminders

### 5.5 Premium Features
- [ ] Integrate StoreKit for in-app purchases
- [ ] Create premium feature gating
- [ ] Add advanced eco-reports
- [ ] Implement design marketplace
- [ ] Add subscription management

### 5.6 UX Polish & Accessibility
- [ ] Add haptic feedback throughout the app
- [ ] Implement VoiceOver support for all views
- [ ] Add dynamic type and color-blind modes
- [ ] Optimize for reduced motion preferences
- [ ] Add offline mode with local caching

## Development Guidelines

### Task Management
- Each task should be completable in 1-2 hours
- Tasks are designed to be independent where possible
- Mark tasks complete only when fully functional
- Test each task on simulator and device before marking complete

### Code Quality
- Follow AGENTS.md style guidelines
- Write unit tests for all new functionality
- Use SwiftUI previews for UI development
- Document complex algorithms and models

### Version Control
- **Mainline development** - work directly on main branch, no feature branches
- Commit frequently with descriptive messages following conventional commit format
- Push each commit to origin immediately after committing
- Tag releases at phase completion

### Testing Strategy
- Unit tests for business logic and algorithms
- UI tests for critical user flows
- Manual testing on multiple device types
- Beta testing via TestFlight for each phase

## Dependencies & Prerequisites
- Xcode 16+
- iOS 17+ / iPadOS 17+ / macOS 14+
- LiDAR-capable device for AR features
- Apple Developer Program membership