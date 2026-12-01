# SteveCFDNS macOS Redesign Spec

## Status

- Platform: macOS 26 (Tahoe) redesign
- Scope: `SteveCFDNSMac` presentation layer
- Shared layers: keep existing repositories, models, cache, auth, StoreKit, and most view models
- Strategy: stop extending iOS-first screens with more `#if os(macOS)` branches; create a Mac-first shell and Mac-specific workspace views
- Visual reference: Surge for Mac for shell, sidebar, toolbar, and utility-panel tone; Things 3 remains a secondary reference for density discipline and restraint

## Design Intent

SteveCFDNS for macOS should feel like a native desktop utility, not like an iPad app inside a Mac window.

This redesign now targets a Surge-like desktop utility character, with Things 3 kept as a density reference:

- A single stable window with a permanent source list, a focused content column, and a utility-style detail workspace.
- Dense information is shown with restraint: fewer cards, fewer tinted surfaces, and less visual competition.
- Hierarchy comes from spacing, typography, and selection state, not from large gradients or oversized action tiles.
- Secondary editing stays close to the current context through inspectors and small sheets.
- The interface should feel like a professional tool: compact chrome, obvious current focus, and minimal mode switching.

The redesign follows these Apple platform patterns:

- Use `NavigationSplitView` as the root navigational structure for hierarchical, multicolumn workflows.
- Place search at the navigation container level so macOS presents it in the trailing toolbar region.
- Prefer `Table` for data-dense collections like zones, DNS records, and rules.
- Use `inspector` for contextual properties and secondary controls instead of pushing everything into modal forms.
- Use standard toolbars and let toolbar grouping, search placement, and Liquid Glass behavior come from system components.
- Remove custom heavy backgrounds behind toolbars, sidebars, and sheets that interfere with the system material.

## Surge Reference Principles

These are the reference traits extracted from Surge for Mac and mapped to SteveCFDNS:

- Utility sidebar
  - The first column should feel like a control surface: compact account/status summary, durable navigation, and clear counts.
- Instrumented content list
  - The center column should behave like a monitor or configuration list, with compact rows, restrained metadata, and obvious selection.
- Tool-oriented detail area
  - The detail area should read like a dashboard for the selected zone, with a slim header, strong workspace switcher, and lower-noise management panels.
- Toolbar-first actions
  - Frequent actions belong in the title bar and compact headers, not inside large in-content CTA blocks.
- Neutral surfaces
  - Use system materials and subtle grouped backgrounds; avoid colorful panels unless status meaning requires it.
- Local editing
  - Editing should happen inline, in inspectors, or in compact sheets rather than deep navigation flows.
- Professional tone
  - Typography, spacing, and iconography should skew toward a network utility, not a consumer productivity app.

## Current Gaps

- `SteveCFDNSMacRootView` only adds a desktop sidebar around shared iOS views.
- The zone flow is still `List -> NavigationLink -> mobile-style detail`.
- Settings, login, and paywall use long single-column mobile layouts.
- Too many workflows still rely on sheets and stacked navigation rather than persistent desktop workspaces.
- The current macOS target lacks a toolbar/commands strategy and desktop selection model.

## Product Decisions

- The macOS app keeps the existing two top-level product areas for now: Zones and Settings.
- Phase 1 focuses on shell and zone workspace only.
- Settings stays accessible during Phase 1, but the long-term target is a dedicated macOS Settings scene.
- Shared business logic remains in the existing `SteveCFDNS` module.
- Mac-specific presentation code lives under `SteveCFDNSMac/`.

## Architecture

### Shared

- `AuthManager`
- `StoreManager`
- `ZoneRepository`
- `ZoneListViewModel`
- `ZoneDetailViewModel`
- Existing API models and cache models

### macOS-specific presentation

- `SteveCFDNSMacRootView`
- `MacZoneWorkspaceView`
- Future: `MacZoneDetailWorkspaceView`, `MacSettingsScene`, `MacLoginWindowView`, `MacPaywallSheetView`

## Target Information Architecture

### Root shell

- Sidebar column: source list and smart filters
- Content column: focused zone list
- Detail column: selected zone workspace

### Zones workspace

- Sidebar: `All Zones`, `Needs Attention`, `Expiring Soon`, `Paused`
- Content column: searchable zone list with compact operational metadata and refresh context
- Detail column: selected zone summary, persistent module rail, and low-noise overview dashboard
- Secondary properties and low-frequency controls: trailing inspector

### Settings

- Dedicated macOS settings window
- Source list on the left, detail pane on the right
- Categories: General, Accounts, Subscription, About
- No tab-bar style presentation

## Implementation Phases

### Phase 1: Shell and Zone Workspace

- Replace the nested split-view shell with a single three-column workspace.
- Introduce a source-list model inspired by Surge for Mac.
- Move search into the workspace level.
- Add a toolbar strategy for account switching, refresh, and add zone.
- Replace the zone table-first center column with a denser utility-style list experience.

### Phase 2: Zone Detail Workspace

- Replace mobile-style detail list with a desktop summary workspace.
- Add quick actions for DNS, SSL, analytics, rules, and workers.
- Add inspector-based metadata and management actions.

### Phase 3: Settings / Login / Paywall

- Move settings to a dedicated settings scene with a source list.
- Replace the current split login layout with a compact desktop authentication window.
- Replace the reused mobile paywall with a Mac-specific purchase sheet.

### Phase 4: DNS / Rules Desktop Conversion

- Keep DNS and rules main lists as `Table`, because they are data-dense management surfaces.
- Use inspectors for fast edits and sheets for advanced edits.
- Add contextual menus and keyboard shortcuts.
- Tone down inspector styling so it feels like a utility panel, not a stack of mobile cards.

### Phase 5: Commands and Polish

- Add `ToolbarCommands()`.
- Add app commands for refresh, search, sidebar toggle, and settings.
- Validate light/dark mode, reduce motion, keyboard navigation, and window resizing.

## Second-Pass Visual Calibration

- Zone list rows now use a denser utility-app rhythm with rounded selection treatment and subtle hover feedback.
- Zone detail headers now use tighter typography, compact metadata pills, and small metric cards instead of loose metadata strings.
- DNS and rules workspaces now share the same header rhythm as the main zone workspace, with compact count pills and smaller controls.
- DNS and rules inspectors now read as utility panels: denser spacing, clearer save buttons, and quieter editor backgrounds.
- Analytics, SSL, and workers should use dedicated macOS wrappers instead of shared mobile-first screens.
- Settings should also absorb low-interaction support surfaces directly into the Mac settings window, especially About, token diagnostics, and logs.
- The accounts pane should behave like a compact source list plus summary cards, not a generic form beside a default `List`.
- The subscription pane should lead with plan state and grouped actions, not a tall stack of labeled rows.
- The zone detail workspace should move from a horizontal pill switcher to a persistent module rail, matching the behavior of desktop network utilities.

## Surge-Inspired Calibration

- The main workspace should move further toward a utility-app shell: tighter sidebar hierarchy, compact toolbar actions, and slimmer content headers.
- The zone list should read more like a monitored inventory than a card list: less border chrome, more precise metadata, and stronger status markers.
- The detail header should shift away from “summary cards first” toward “selected object + operational context first”.
- Overview sections should feel like configuration groups, not marketing panels.
- DNS and rules surfaces should share one utility-header grammar: compact metrics, compact controls, and tables that read like configuration inventories.
- The overview panel should act as a workbench index, with grouped module launchers and concise zone facts instead of repeated dashboard cards.
- SSL, analytics, and workers should use that same grammar as well, while still choosing the right primary surface for each domain: grouped controls for SSL, charts for analytics, and `Table` for workers inventory.

## File-Level Task Breakdown

### Immediate files

- `docs/macos-redesign-spec.md`
  - Persist the redesign plan and source-backed rationale.

- `SteveCFDNSMac/SteveCFDNSMacRootView.swift`
  - Remove the nested shell.
  - Hold authentication and repository bootstrap only.
  - Route authenticated users directly into the Mac workspace.

- `SteveCFDNSMac/MacZoneWorkspaceView.swift`
  - Own the full three-column workspace.
  - Add the Surge-style source list and smart filters.
  - Present a denser zone list and a module-driven detail workspace.

### Deferred but planned files

- `SteveCFDNSMac/MacCommands.swift`
  - Add toolbar customization and desktop commands.

- `SteveCFDNSMac/MacSettingsScene.swift`
  - Dedicated settings scene for macOS with source list and detail panes.

- `SteveCFDNSMac/MacLoginWindowView.swift`
  - Compact desktop login surface.

- `SteveCFDNSMac/MacPaywallSheetView.swift`
  - Native desktop monetization surface inspired by Things-style sheet discipline.

## Phase 1 UX Requirements

- Smart filters must be visible in a persistent source list.
- Selecting a zone must update a persistent detail column without pushing a new page.
- Search must be available at the workspace level.
- Empty state must feel native on macOS.
- Refresh and add-zone actions must live in the toolbar, not in oversized in-content buttons.
- Account switching and Settings must stay reachable without leaving the main window.
- The overview should prefer grouped rows and segmented controls over large colored action cards.

## Phase 1 Acceptance Criteria

- `SteveCFDNSMac` launches into a single multicolumn workspace.
- Zone browsing no longer depends on `ZoneListView` as the primary macOS surface.
- A selected zone renders in a persistent detail region.
- Search filters the zone list in place.
- Settings no longer render as a tab view.
- Login and paywall no longer render as reused mobile layouts.
- Existing repository refresh and add-zone behavior continues to work.
- The macOS target builds without new project-structure regressions.

## Implementation Notes

- Favor a `List` for the main zone column because it better matches the Surge-style object browser rhythm.
- Keep `Table` for DNS and rules, where columnar management is genuinely useful.
- Avoid custom glass backgrounds in the toolbar region; let system materials render there.
- Use grouped panels sparingly and keep corner radii and tinting restrained.
- Reuse current management destinations where practical, but avoid letting them define the root Mac experience.

## Official References

- Adopting Liquid Glass
  - <https://developer.apple.com/documentation/technologyoverviews/adopting-liquid-glass/>
- WWDC 2025: Build a SwiftUI app with the new design
  - <https://developer.apple.com/videos/play/wwdc2025/323/>
- WWDC 2025: Build an AppKit app with the new design
  - <https://developer.apple.com/videos/play/wwdc2025/310/>
- Human Interface Guidelines: Designing for macOS
  - <https://developer.apple.com/design/Human-Interface-Guidelines/designing-for-macos>
- NavigationSplitView
  - <https://developer.apple.com/documentation/swiftui/navigationsplitview/>
- Adding a search interface to your app
  - <https://developer.apple.com/documentation/swiftui/adding-a-search-interface-to-your-app/>
- Table
  - <https://developer.apple.com/documentation/swiftui/table/>
- toolbar(id:content:)
  - <https://developer.apple.com/documentation/swiftui/view/toolbar(id:content:)/>
- inspector(isPresented:content:)
  - <https://developer.apple.com/documentation/swiftui/view/inspector(ispresented:content:)/>
- SearchToolbarBehavior
  - <https://developer.apple.com/documentation/swiftui/searchtoolbarbehavior/>
