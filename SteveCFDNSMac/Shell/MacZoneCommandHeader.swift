import AppKit
import SwiftUI

/// Floating macOS 26 Liquid Glass navigation & direct action header for a selected Zone.
/// Surfaces all 5 domain modules AND 1-click contextual domain actions directly in the workspace
/// so users never have to hunt in top-right overflow menus.
struct MacZoneCommandHeader: View {
    @Environment(\.openWindow) private var openWindow
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    let zone: Zone
    let session: MacZoneSessionStore
    @Bindable var coordinator: MacWindowCoordinator
    let onExportBIND: () -> Void

    private struct AnalyticsRangeOption: Identifiable, Hashable {
        let days: Int
        let label: String
        var id: Int { days }
    }

    private static let analyticsRanges: [AnalyticsRangeOption] = [
        .init(days: 1, label: L10n.analyticsRange1d),
        .init(days: 7, label: L10n.analyticsRange7d),
        .init(days: 30, label: L10n.analyticsRange30d),
    ]

    var body: some View {
        GlassEffectContainer(spacing: 10) {
            ViewThatFits(in: .horizontal) {
                headerRow(compactActions: false)
                headerRow(compactActions: true)
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)
            .padding(.bottom, 8)
        }
    }

    private func headerRow(compactActions: Bool) -> some View {
        HStack(spacing: 12) {
            MacMailCategoryPicker(
                items: MacZonePanel.allCases,
                selection: $coordinator.activePanel,
                title: \.title,
                systemImage: \.systemImage,
                tint: MacStatusPalette.panelTint,
                badgeCount: { panel in
                    switch panel {
                    case .dns:
                        let count = session.dnsViewModel.records.count
                        return count > 0 ? count : nil
                    case .rules:
                        let count = session.rulesOverviewViewModel.totalRuleCount + session.pageRuleViewModel.rules.count
                        return count > 0 ? count : nil
                    default:
                        return nil
                    }
                },
                collapsesUnselected: true
            )
            .fixedSize(horizontal: true, vertical: false)

            Spacer(minLength: 8)

            contextualActionGroup(compact: compactActions)
                .fixedSize(horizontal: true, vertical: false)
                .animation(reduceMotion ? nil : .snappy(duration: 0.24), value: coordinator.activePanel)
        }
    }

    @ViewBuilder
    private func compactActionLabel(_ title: String, systemImage: String, compact: Bool) -> some View {
        if compact {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
        } else {
            Label(title, systemImage: systemImage)
        }
    }

    @ViewBuilder
    private func contextualActionGroup(compact: Bool) -> some View {
        switch coordinator.activePanel {
        case .overview:
            HStack(spacing: 8) {
                Button {
                    coordinator.activeSheet = .selectivePurge(zone)
                } label: {
                    compactActionLabel(
                        String(localized: "mac.action.selectivePurgeShort", defaultValue: "选择性清缓存"),
                        systemImage: "line.3.horizontal.decrease",
                        compact: compact
                    )
                }
                .buttonStyle(.glass)
                .help(String(localized: "mac.zone.selectivePurge", defaultValue: "选择性清除缓存…"))

                Button {
                    coordinator.pendingPurgeAllZone = zone
                } label: {
                    compactActionLabel(
                        String(localized: "mac.action.purgeAllShort", defaultValue: "清全部缓存"),
                        systemImage: "trash",
                        compact: compact
                    )
                }
                .buttonStyle(.glass)
                .help(L10n.zonePurgeAllAction)

                if !coordinator.isStandaloneZoneWindow {
                    Button {
                        openWindow(
                            id: MacSceneID.zoneFocus,
                            value: MacZoneWindowPayload(zoneID: zone.id, initialPanel: coordinator.activePanel)
                        )
                    } label: {
                        Label(
                            String(localized: "mac.zone.openInNewWindow", defaultValue: "在新窗口打开"),
                            systemImage: "macwindow.badge.plus"
                        )
                        .labelStyle(.iconOnly)
                    }
                    .buttonStyle(.glass)
                    .help(String(localized: "mac.zone.openInNewWindow", defaultValue: "在新窗口打开"))
                }

                if let dashboardURL = URL(string: "https://dash.cloudflare.com/\(zone.account.id)/\(zone.name)") {
                    Button {
                        NSWorkspace.shared.open(dashboardURL)
                    } label: {
                        Label(
                            String(localized: "mac.zone.openInCloudflare", defaultValue: "在 Cloudflare Dashboard 打开"),
                            systemImage: "safari"
                        )
                        .labelStyle(.iconOnly)
                    }
                    .buttonStyle(.glass)
                    .help(String(localized: "mac.zone.openInCloudflare", defaultValue: "在 Cloudflare Dashboard 打开"))
                }
            }

        case .dns:
            HStack(spacing: 8) {
                Button {
                    coordinator.isBINDImporterPresented = true
                } label: {
                    compactActionLabel(
                        String(localized: "mac.dns.importShort", defaultValue: "导入"),
                        systemImage: "square.and.arrow.down",
                        compact: compact
                    )
                }
                .buttonStyle(.glass)
                .help(L10n.dnsImportRecords)

                Button {
                    onExportBIND()
                } label: {
                    compactActionLabel(
                        String(localized: "mac.dns.exportShort", defaultValue: "导出"),
                        systemImage: "square.and.arrow.up",
                        compact: compact
                    )
                }
                .buttonStyle(.glass)
                .help(L10n.dnsExportRecords)

                Button {
                    coordinator.activeSheet = .dnsEditor(zone: zone, record: nil)
                } label: {
                    Label(
                        String(localized: "mac.dns.newRecordShort", defaultValue: "新建记录"),
                        systemImage: "plus"
                    )
                }
                .buttonStyle(.glassProminent)
            }

        case .rules:
            HStack(spacing: 8) {
                if coordinator.rulesSurface == .rulesets {
                    let phaseVM = session.phaseRulesViewModel(for: coordinator.selectedRulesPhase)
                    if phaseVM.rules.count >= 2 {
                        Button {
                            coordinator.activeSheet = .phaseRuleReorder(
                                zone: zone,
                                phase: coordinator.selectedRulesPhase
                            )
                        } label: {
                            compactActionLabel(
                                String(localized: "mac.rules.reorder", defaultValue: "调整顺序"),
                                systemImage: "arrow.up.arrow.down",
                                compact: compact
                            )
                        }
                        .buttonStyle(.glass)
                        .help(String(localized: "mac.rules.reorder", defaultValue: "调整顺序"))
                    }
                }

                Button {
                    if coordinator.rulesSurface == .rulesets {
                        coordinator.activeSheet = .phaseRuleEditor(
                            zone: zone,
                            phase: coordinator.selectedRulesPhase,
                            rule: nil
                        )
                    } else {
                        coordinator.activeSheet = .pageRuleEditor(zone: zone, rule: nil)
                    }
                } label: {
                    Label(
                        coordinator.rulesSurface == .rulesets
                            ? String(localized: "mac.rules.newShort", defaultValue: "新建规则")
                            : String(localized: "mac.pagerules.newShort", defaultValue: "新建 Page Rule"),
                        systemImage: "plus"
                    )
                }
                .buttonStyle(.glassProminent)
            }

        case .ssl:
            HStack(spacing: 8) {
                Button {
                    openWindow(id: MacSceneID.diagnostics)
                } label: {
                    compactActionLabel(
                        L10n.permissionCheckPageTitle,
                        systemImage: "checkmark.shield",
                        compact: compact
                    )
                }
                .buttonStyle(.glass)
                .help(L10n.permissionCheckPageTitle)

                Button {
                    coordinator.pendingPurgeAllZone = zone
                } label: {
                    compactActionLabel(
                        String(localized: "mac.action.purgeAllShort", defaultValue: "清全部缓存"),
                        systemImage: "trash",
                        compact: compact
                    )
                }
                .buttonStyle(.glass)
                .help(L10n.zonePurgeAllAction)
            }

        case .analytics:
            let analyticsVM = session.analyticsViewModel
            let selectedOption = Self.analyticsRanges.first { $0.days == analyticsVM.selectedRangeDays } ?? Self.analyticsRanges[1]

            HStack(spacing: 8) {
                if analyticsVM.isLoading {
                    ProgressView()
                        .controlSize(.small)
                }

                MacGlassSegmentedControl(
                    items: Self.analyticsRanges,
                    selection: Binding(
                        get: { selectedOption },
                        set: { analyticsVM.selectedRangeDays = $0.days }
                    ),
                    title: \.label,
                    tint: { _ in .orange }
                )
            }
        }
    }
}
