import SwiftUI

struct MacInspectorHostView: View {
    @Environment(MacAppContainer.self) private var appContainer
    @Bindable var coordinator: MacWindowCoordinator
    let selectedZone: Zone?

    private var subject: MacInspectorSubject {
        if coordinator.isShowingWorkers {
            let accountID = coordinator.selectedWorkersAccountID ?? appContainer.zoneListStore.mergedAccounts.first?.id
            if let accountID, let workerID = coordinator.selectedWorkerID {
                let vm = appContainer.workerViewModel(for: accountID)
                if let script = vm.scripts.first(where: { $0.id == workerID }) {
                    return .worker(script)
                }
            }
            return .empty
        }

        guard let zone = selectedZone else { return .empty }
        let session = appContainer.session(for: zone)

        switch coordinator.activePanel {
        case .dns:
            let selected = session.dnsViewModel.records.filter {
                coordinator.selectedDNSRecordIDs.contains($0.id)
            }
            if selected.count == 1, let record = selected.first {
                return .dnsSingle(zone: zone, record: record)
            }
            if selected.count > 1 {
                return .dnsMultiple(zone: zone, records: selected)
            }
            return .zone(zone)

        case .rules:
            if coordinator.rulesSurface == .rulesets,
               coordinator.selectedPhaseRuleIDs.count == 1,
               let id = coordinator.selectedPhaseRuleIDs.first,
               let rule = session.phaseRulesViewModel(for: coordinator.selectedRulesPhase).rules.first(where: { $0.id == id }) {
                return .phaseRule(zone: zone, phase: coordinator.selectedRulesPhase, rule: rule)
            }
            if coordinator.rulesSurface == .pageRules,
               let id = coordinator.selectedPageRuleID,
               let rule = session.pageRuleViewModel.rules.first(where: { $0.id == id }) {
                return .pageRule(zone: zone, rule: rule)
            }
            return .zone(zone)

        case .overview, .ssl, .analytics:
            return .zone(zone)
        }
    }

    var body: some View {
        Group {
            switch subject {
            case .empty:
                ContentUnavailableView(
                    String(localized: "mac.inspector.empty.title", defaultValue: "暂无选中项"),
                    systemImage: "sidebar.right",
                    description: Text(
                        String(localized: "mac.inspector.empty.desc", defaultValue: "选择域名、DNS 记录、规则或 Worker 脚本即可在此查看与快速编辑。")
                    )
                )

            case .zone(let zone):
                let session = appContainer.session(for: zone)
                MacZoneMetadataInspectorView(
                    zone: zone,
                    detailViewModel: session.detailViewModel,
                    coordinator: coordinator
                )

            case .dnsSingle(let zone, let record):
                let session = appContainer.session(for: zone)
                MacDNSInspectorEditor(
                    zone: zone,
                    record: record,
                    repository: session.dnsRepository,
                    coordinator: coordinator
                )
                .id(record.id)

            case .dnsMultiple(let zone, let records):
                let session = appContainer.session(for: zone)
                MacDNSMultiSelectionInspectorView(
                    zone: zone,
                    records: records,
                    repository: session.dnsRepository,
                    coordinator: coordinator
                )

            case .phaseRule(let zone, let phase, let rule):
                let session = appContainer.session(for: zone)
                MacPhaseRuleInspectorEditor(
                    zone: zone,
                    phase: phase,
                    rule: rule,
                    viewModel: session.phaseRulesViewModel(for: phase),
                    coordinator: coordinator
                )
                .id(rule.id)

            case .pageRule(let zone, let rule):
                let session = appContainer.session(for: zone)
                MacPageRuleInspectorEditor(
                    zone: zone,
                    rule: rule,
                    repository: session.pageRuleRepository,
                    viewModel: session.pageRuleViewModel,
                    coordinator: coordinator
                )
                .id(rule.id)

            case .worker(let script):
                MacWorkerInspectorView(script: script, coordinator: coordinator)
                    .id(script.id)
            }
        }
        .scrollEdgeEffectStyle(.soft, for: .top)
    }
}
