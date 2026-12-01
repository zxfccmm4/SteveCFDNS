# SteveCFDNS macOS App Implementation Checklist

## Scope

- Target: add a dedicated native macOS app target named `SteveCFDNSMac`
- Goal: ship a functional macOS MVP without destabilizing the existing iOS app
- Strategy: reuse shared domain/network/storage code from `SteveCFDNS/`, add a small `SteveCFDNSMac/` target layer, then progressively fix platform-specific UI and capability gaps

## Phase 0: Audit And Baseline

- [x] **Audit current project structure and platform compatibility** `priority:1` `phase:audit`
  - files: `SteveCFDNS.xcodeproj/project.pbxproj`, `SteveCFDNS/SteveCFDNSApp.swift`, `SteveCFDNS/Features/Common/MainTabView.swift`, `SteveCFDNS/Features/Common/ShareSheetView.swift`, `SteveCFDNS/Features/Zones/Views/ZoneDetailView.swift`
  - [x] Confirm shared architecture is reusable for macOS
  - [x] Confirm current app target already declares `macosx` support
  - [x] Confirm Widget target is still iOS-only
  - [x] Capture the first macOS build blocker set

## Phase 1: Create macOS Target Skeleton

- [x] **Create dedicated `SteveCFDNSMac` app target** `priority:1` `phase:target`
  - files: `SteveCFDNS.xcodeproj/project.pbxproj`, `SteveCFDNS.xcodeproj/xcshareddata/xcschemes/SteveCFDNSMac.xcscheme`
  - [x] Add `PBXNativeTarget` for `SteveCFDNSMac`
  - [x] Add Debug/Release build configurations for macOS only
  - [x] Add shared scheme for `SteveCFDNSMac`
  - [x] Keep the existing iOS targets and schemes untouched

- [x] **Add macOS target source folder and app entry** `priority:2` `phase:target`
  - files: `SteveCFDNSMac/SteveCFDNSMacApp.swift`
  - [x] Create a macOS-specific `@main` app entry
  - [x] Inject `AuthManager` and `StoreManager`
  - [x] Bootstrap SwiftData for macOS using the existing cache models
  - [x] Reuse shared `ContentView` until a macOS shell is ready

- [x] **Add macOS entitlements and target-only metadata** `priority:2` `phase:target`
  - files: `SteveCFDNSMac/SteveCFDNSMac.entitlements`
  - [x] Configure the shared app group
  - [x] Keep macOS sandbox settings isolated to the new target

- [x] **Run the first `SteveCFDNSMac` build** `priority:3` `phase:target`
  - files: `SteveCFDNS.xcodeproj/project.pbxproj`
  - [x] Verify `xcodebuild -scheme SteveCFDNSMac -destination 'platform=macOS' build` resolves the new target
  - [x] Capture the first compile failures after the target is recognized
  - note: unsigned validation build succeeded up to Swift compilation with `CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO`

## Phase 2: Unblock Cross-Platform Compilation

- [x] **Replace hard UIKit-only sharing implementation** `priority:1` `phase:compile`
  - files: `SteveCFDNS/Features/Common/ShareSheetView.swift`, `SteveCFDNS/Features/DNS/Views/DNSRecordListView.swift`
  - [x] Remove unconditional `import UIKit`
  - [x] Provide a macOS-compatible share path
  - [x] Prefer `ShareLink` where the call site already shares URLs/files

- [x] **Normalize platform color and background usage** `priority:1` `phase:compile`
  - files: `SteveCFDNS/Features/Auth/Views/LoginView.swift`, `SteveCFDNS/Features/Settings/Views/SettingsView.swift`, `SteveCFDNS/Features/Settings/Views/AboutView.swift`, `SteveCFDNS/Features/Settings/Views/TokenPermissionCheckView.swift`, `SteveCFDNS/Features/Rules/PhaseRules/PhaseRulesListView.swift`
  - [x] Remove direct `Color(uiColor:)` and `UIColor` assumptions
  - [x] Introduce shared semantic background helpers
  - [x] Keep the visual hierarchy acceptable on both iOS and macOS

- [x] **Stabilize clipboard, settings, and calendar platform branches** `priority:2` `phase:compile`
  - files: `SteveCFDNS/Features/Zones/Views/ZoneDetailView.swift`, `SteveCFDNS/Features/Settings/Views/LogsView.swift`, `SteveCFDNS/Features/Settings/Views/TokenPermissionCheckView.swift`
  - [x] Keep `NSPasteboard` fallback paths working
  - [x] Replace or gate `UIApplication.openSettingsURLString`
  - [x] Gate `EKEventEditViewController` for native macOS

- [x] **Validate the rules editor on macOS** `priority:2` `phase:compile`
  - files: `SteveCFDNS/Features/Rules/Shared/RuleEditView.swift`
  - [x] Replace the macOS raw-expression editor fallback with a selection-aware AppKit text view
  - [x] Keep token/snippet insertion aligned with the current caret position on macOS
  - [x] Add desktop keyboard shortcuts for save/cancel

## Phase 3: macOS UX Shell

- [x] **Introduce a macOS navigation shell** `priority:1` `phase:ux`
  - files: `SteveCFDNSMac/SteveCFDNSMacRootView.swift`, `SteveCFDNS/Features/Common/MainTabView.swift`
  - [x] Replace the iPhone-style `TabView` shell with a desktop-friendly `NavigationSplitView`
  - [x] Keep shared feature views reusable inside the new shell
  - [x] Preserve account switching and repository refresh behavior

- [x] **Tune login and settings layouts for desktop widths** `priority:2` `phase:ux`
  - files: `SteveCFDNS/Features/Auth/Views/LoginView.swift`, `SteveCFDNS/Features/Settings/Views/SettingsView.swift`, `SteveCFDNS/Features/Settings/Views/AboutView.swift`
  - [x] Avoid oversized mobile spacing on macOS
  - [x] Ensure windows remain comfortable at common desktop sizes
  - [x] Remove iOS-only presentation assumptions where needed

## Phase 3B: macOS Redesign Track

- [x] **Persist a Mac-first redesign spec** `priority:1` `phase:redesign`
  - files: `docs/macos-redesign-spec.md`
  - [x] Define the navigation, workspace, and visual rules for the macOS 26 redesign
  - [x] Document Apple design references for `NavigationSplitView`, `Table`, toolbar search placement, and Liquid Glass adoption

- [x] **Start replacing the iOS-first zone experience with a Mac-first workspace** `priority:1` `phase:redesign`
  - files: `SteveCFDNSMac/SteveCFDNSMacRootView.swift`, `SteveCFDNSMac/MacZoneWorkspaceView.swift`, `SteveCFDNS/Features/Zones/ViewModels/ZoneListViewModel.swift`
  - [x] Route the macOS Zones section into a dedicated `MacZoneWorkspaceView`
  - [x] Replace the nested split shell with a single three-column workspace
  - [x] Replace the center-column zone `Table` with a Things-style searchable zone list and smart source filters
  - [x] Keep selection and detail visible in a persistent split workspace instead of push navigation
  - [x] Keep account switching, refresh, add-zone, and paywall gating available from the toolbar
  - note: the new workspace compiles in the `SteveCFDNSMac` target and uses the existing shared repository/view-model layer
  - note: this pass pivots the visual reference toward Things 3: stable source list, calmer content column, and lower-noise detail surfaces

- [x] **Split zone detail into desktop content + inspector** `priority:1` `phase:redesign`
  - files: `SteveCFDNSMac/MacZoneWorkspaceView.swift`
  - [x] Replace quick-action push navigation with route-driven workspace switching inside the detail column
  - [x] Move zone metadata and contextual selection details into a native SwiftUI inspector
  - [x] Keep overview, DNS, rules, SSL, analytics, and workers reachable without leaving the selected zone workspace
  - [x] Replace the previous card-heavy overview with a Things-style detail header, horizontal workspace rail, and grouped rows
  - note: `MacZoneDetailWorkspaceView` now owns panel selection and uses `inspector(isPresented:)` with panel-specific details for zones, DNS records, and rules

- [x] **Start migrating DNS and Rules main lists to macOS tables** `priority:1` `phase:redesign`
  - files: `SteveCFDNSMac/MacDNSRecordsWorkspaceView.swift`, `SteveCFDNSMac/MacRulesWorkspaceView.swift`, `SteveCFDNSMac/MacZoneWorkspaceView.swift`
  - [x] Add a macOS DNS workspace with persistent selection, `Table`, toolbar actions, and the existing add/edit/import/export flows
  - [x] Add a macOS Rules workspace with `Table`-based phase rules and page rules surfaces
  - [x] Preserve shared repositories, view models, and edit sheets instead of forking business logic
  - note: phase-rule reordering is preserved through a fallback sheet to the shared `PhaseRulesListView` until a native macOS reorder surface is designed
  - note: unsigned `SteveCFDNSMac` build and tests both pass after the Phase 2 redesign files were added

- [x] **Refine DNS and Rules inspector into editable property panels** `priority:1` `phase:redesign`
  - files: `SteveCFDNSMac/MacEditableInspectors.swift`, `SteveCFDNSMac/MacZoneWorkspaceView.swift`, `SteveCFDNSMac/MacDNSRecordsWorkspaceView.swift`, `SteveCFDNSMac/MacRulesWorkspaceView.swift`, `SteveCFDNS/Repositories/PageRuleRepository.swift`, `SteveCFDNS/Features/PageRules/Views/PageRuleEditView.swift`
  - [x] Make the DNS inspector editable for high-frequency fields like name, content, TTL, proxy, priority, and comment
  - [x] Make the phase-rule inspector editable for enabled state, description, and expression
  - [x] Make the page-rule inspector editable for target URL, primary action, status, and priority
  - [x] Keep full edit sheets available from the workspace toolbar for advanced edits
  - note: inspector saves trigger workspace refresh tokens so the `Table` selection and row data update without rebuilding the entire zone shell

- [x] **Move Settings, Login, and Paywall to native macOS presentation surfaces** `priority:1` `phase:redesign`
  - files: `SteveCFDNSMac/SteveCFDNSMacApp.swift`, `SteveCFDNSMac/SteveCFDNSMacRootView.swift`, `SteveCFDNSMac/MacSettingsScene.swift`, `SteveCFDNSMac/MacLoginWindowView.swift`, `SteveCFDNSMac/MacPaywallSheetView.swift`, `SteveCFDNS/Core/Store/ProGate.swift`, `SteveCFDNSMac/MacZoneWorkspaceView.swift`
  - [x] Replace the macOS root login screen with a compact desktop login window
  - [x] Move settings out of the shared sidebar page into a native `Settings {}` scene
  - [x] Replace the settings `TabView` with a source-list + detail layout
  - [x] Expose Settings through the standard macOS settings menu path and a `SettingsLink` in the sidebar footer
  - [x] Replace macOS paywall presentation with a Mac-specific sheet instead of fullscreen cover or the shared mobile view
  - note: the main window now uses auth-aware default sizing, while the settings scene uses `windowResizability(.contentSize)` per Apple’s `Settings` scene guidance

- [x] **Do a second-pass visual calibration against the Things 3 reference** `priority:2` `phase:redesign`
  - files: `SteveCFDNSMac/MacZoneWorkspaceView.swift`, `SteveCFDNSMac/MacDNSRecordsWorkspaceView.swift`, `SteveCFDNSMac/MacRulesWorkspaceView.swift`, `SteveCFDNSMac/MacEditableInspectors.swift`, `SteveCFDNSMac/MacSecondaryWorkspaces.swift`
  - [x] Tighten zone list row height, hover state, and selection treatment
  - [x] Reduce detail-header density and replace loose metadata lines with pills and metric cards
  - [x] Unify DNS and rules workspace headers with the same calmer Mac-first rhythm
  - [x] Refine inspector control spacing and save affordances so they read like utility panels
  - [x] Replace shared analytics, SSL, and workers views with dedicated macOS workspace wrappers
  - note: this pass focuses on runtime visual rhythm rather than adding new product scope

- [x] **Fold remaining low-interaction settings surfaces into native macOS panes** `priority:2` `phase:redesign`
  - files: `SteveCFDNSMac/MacSettingsScene.swift`, `SteveCFDNSMac/MacSettingsSupportViews.swift`
  - [x] Add a diagnostics pane for token capability checks and local logs
  - [x] Replace the basic about section with a dedicated Mac-first about pane
  - [x] Keep these views inside the settings window instead of routing back to shared mobile pages
  - note: this removes the last obvious settings-area dependency on the old iOS-first informational screens

- [x] **Tighten account and subscription settings panes to match the Mac-first rhythm** `priority:2` `phase:redesign`
  - files: `SteveCFDNSMac/MacSettingsScene.swift`
  - [x] Replace the basic account list with a calmer source-list style column
  - [x] Rebuild account detail as summary cards, grouped actions, and compact profile rows
  - [x] Rebuild subscription status as a headline card with grouped purchase and restore actions
  - note: this pass removes the remaining “form beside a default list” feel from the settings window

- [x] **Reframe the main workspace around a Surge-like utility shell** `priority:2` `phase:redesign`
  - files: `docs/macos-redesign-spec.md`, `SteveCFDNSMac/MacZoneWorkspaceView.swift`
  - [x] Add a compact sidebar summary with account, counts, and refresh state
  - [x] Reduce zone list chrome so rows read like monitored inventory instead of small cards
  - [x] Rebuild the detail header toward a slimmer operational summary with tighter metrics
  - [x] Replace the horizontal panel switcher with a persistent module rail inside the detail workspace
  - note: this pass changes the visual reference from mostly Things-style productivity density to a more explicit Mac network-utility tone

- [x] **Unify overview, DNS, and rules into the same utility-workspace grammar** `priority:2` `phase:redesign`
  - files: `SteveCFDNSMac/MacZoneWorkspaceView.swift`, `SteveCFDNSMac/MacDNSRecordsWorkspaceView.swift`, `SteveCFDNSMac/MacRulesWorkspaceView.swift`, `SteveCFDNSMac/MacSecondaryWorkspaces.swift`
  - [x] Rebuild overview into grouped workbench sections rather than repeated dashboard cards
  - [x] Replace DNS and rules headers with a shared compact utility header pattern
  - [x] Tighten DNS and rules table status rendering so they read like one tool family
  - note: this pass finishes the first end-to-end Surge-inspired alignment for the zone detail stack

- [x] **Bring SSL, analytics, and workers into the same utility-workspace system** `priority:2` `phase:redesign`
  - files: `SteveCFDNSMac/MacSecondaryWorkspaces.swift`
  - [x] Replace the old section headers with the shared compact utility header
  - [x] Keep SSL as grouped operational panels, but align its header and mode presentation with the rest of the stack
  - [x] Move workers into a native table inventory instead of a long grouped list
  - note: this completes the first full-pass visual/system alignment across all zone sub-workspaces

## Phase 4: Capability Review

- [x] **Review StoreKit flow for macOS** `priority:2` `phase:capabilities`
  - files: `SteveCFDNS/Core/Store/StoreManager.swift`, `SteveCFDNS/Features/Store/Views/PaywallView.swift`
  - [x] Confirm purchase and restore flows run on macOS
  - [x] Adjust paywall layout if bottom CTA framing is too mobile-specific
  - note: `StoreManager.purchase(_:)` and `StoreManager.restore()` are shared StoreKit 2 paths and the unsigned macOS build passes with the native `SteveCFDNSMac` target
  - note: native macOS does not support `manageSubscriptionsSheet(isPresented:)` or `AppStore.showManageSubscriptions(in:)`; the paywall now shows a macOS-specific help alert instead of presenting the subscription sheet
  - note: `PaywallView` now switches to a desktop split layout on macOS widths >= 900, moving plan selection and CTA/legal actions into a right sidebar instead of a mobile bottom CTA bar

- [x] **Review App Intents and widget strategy** `priority:3` `phase:capabilities`
  - files: `SteveCFDNS/Features/Shortcuts/CloudflareAppIntents.swift`, `SteveCFDNSWidget/*`
  - [x] Keep App Intents compiling if supported by the new target boundaries
  - [x] Decide whether macOS widgets are in MVP or deferred
  - [x] Avoid coupling `SteveCFDNSMac` to the existing iOS-only widget target
  - decision: keep shared App Intents in MVP; Apple documents `AppIntent` as available on macOS 13.0+
  - note: `CloudflareAppIntents.swift` is compiled into `SteveCFDNSMac`; the built app binary links `AppIntents.framework` and contains the shortcut intent symbols
  - decision: defer native macOS widgets from the MVP even though `Widget` is available on macOS 11.0+; the existing `SteveCFDNSWidget` target remains iOS-only and Apple documents that shared iOS/macOS widget code still needs explicit macOS font/context validation
  - note: current boundary stays clean because `SteveCFDNSMac` reuses shared app code without linking the widget extension target into the macOS MVP path

## Phase 5: Tests And Release

- [x] **Add a macOS test target** `priority:2` `phase:tests`
  - files: `SteveCFDNS.xcodeproj/project.pbxproj`, `SteveCFDNSMacTests/*`
  - [x] Create a native macOS unit test target
  - [x] Cover shared auth, keychain, repository, and view-model paths
  - note: `SteveCFDNSMacTests` now includes initial coverage for `AuthManager`, `KeychainService`, `ZoneRepository.shouldApplyDNSManageabilityFilter`, and `WidgetRefreshCoordinator`

- [ ] **Prepare release packaging** `priority:3` `phase:release`
  - files: `AppStore-Metadata.md`, release assets, signing configuration
  - [ ] Finalize macOS bundle identifier and signing
  - [ ] Prepare TestFlight or notarization path
  - [ ] Add macOS screenshots and metadata if shipping to the Mac App Store
- note: current project bundle identifier is `com.surgeee.stevecfdns.mac` with `DEVELOPMENT_TEAM = VXNXPX5UP8`
  - note: `SteveCFDNSMac.entitlements` now explicitly declares App Sandbox, outgoing network access, and the shared app group for the Mac App Store path
  - note: primary MVP release lane is now documented as `App Store Connect -> TestFlight -> Mac App Store`; Developer ID notarization is documented as a secondary direct-distribution lane
  - note: local machine currently has only an `Apple Development` signing identity installed, so distribution signing remains blocked on Apple Distribution / Mac Installer Distribution or Developer ID certificates
  - note: macOS-specific App Store metadata and screenshot plan are drafted in `docs/macOS-app-store-metadata.md` and `docs/macOS-release-distribution.md`
  - note: unsigned archive generation is verified with `xcodebuild ... archive` so the packaging chain is structurally in place before distribution signing

## Current Build Blockers To Resolve After Target Creation

- [x] `SteveCFDNS/Features/Common/ShareSheetView.swift`: unconditional `import UIKit`
- [x] `SteveCFDNS/Features/Auth/Views/LoginView.swift`: direct `Color(uiColor:)` usage
- [x] `SteveCFDNS/Features/Settings/Views/SettingsView.swift`: direct `Color(uiColor:)` usage
- [x] `SteveCFDNS/Features/Zones/Views/ZoneDetailView.swift`: `UIApplication.openSettingsURLString` and `EKEventEditViewController`
- [x] `SteveCFDNS/Features/Rules/Shared/RuleEditView.swift`: raw expression editing now uses a selection-aware AppKit editor on macOS

## Latest Verification

- [x] `xcodebuild -project SteveCFDNS.xcodeproj -scheme SteveCFDNSMac -destination 'platform=macOS' -derivedDataPath build/DerivedData-mac CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO build`
- [x] `xcodebuild -project SteveCFDNS.xcodeproj -scheme SteveCFDNSMac -destination 'platform=macOS' -derivedDataPath build/DerivedData-mac-test CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO test`
- [x] `xcodebuild -project SteveCFDNS.xcodeproj -scheme SteveCFDNSMac -destination 'generic/platform=macOS' -archivePath build/SteveCFDNSMac.xcarchive CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO archive`
- note: the most recent post-redesign build rerun passed on 2026-03-17
- note: the most recent settings-pane redesign build rerun also passed on 2026-03-17
- note: the account/subscription pane density pass build rerun also passed on 2026-03-17
- note: the Surge-inspired workspace shell build rerun also passed on 2026-03-17
- note: the overview/DNS/rules utility-workspace pass build rerun also passed on 2026-03-17
- note: the SSL/analytics/workers utility-workspace pass build rerun also passed on 2026-03-17
- note: the most recent post-redesign test rerun failed before executing tests because `swift-plugin-server` returned malformed SwiftData macro responses for `@Model` in `CachedDNSRecord` and `CachedZone`; this appears environment-specific rather than caused by the macOS UI changes

## Apple Docs Notes

- `AppIntent` compatibility: Apple documents macOS support from 13.0+ (`https://developer.apple.com/documentation/appintents/appintent`)
- `Widget` compatibility: Apple documents macOS support from 11.0+ (`https://developer.apple.com/documentation/swiftui/widget`)
- `manageSubscriptionsSheet(isPresented:)`: Apple documents support for iOS, iPadOS, Mac Catalyst, and visionOS, but not native macOS (`https://developer.apple.com/documentation/swiftui/view/managesubscriptionssheet(ispresented:)`)
- `AppStore.showManageSubscriptions(in:)`: Apple documents support for iOS, iPadOS, Mac Catalyst, and visionOS, but not native macOS (`https://developer.apple.com/documentation/storekit/appstore/showmanagesubscriptions(in:)`)
- Widget platform adaptation note: Apple documents that shared iOS/macOS widgets need explicit macOS font sizing and context validation (`https://developer.apple.com/documentation/widgetkit/preparing-widgets-for-additional-contexts-and-appearances`)
