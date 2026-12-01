import SwiftUI

private struct OptionalBadge: ViewModifier {
    let count: Int

    func body(content: Content) -> some View {
        if count > 0 {
            content.badge(count)
        } else {
            content
        }
    }
}

enum RulesOverviewZoomSource: Hashable {
    case phase(RulesetPhase.ID)
    case legacyPageRules
}

struct RulesOverviewView: View {

    @Environment(\.apiClient) private var apiClient
    @State private var viewModel: RulesOverviewViewModel
    @Namespace private var zoomNamespace

    private let zoneId: String

    init(zoneId: String, apiClient: CloudflareAPIClient) {
        self.zoneId = zoneId
        _viewModel = State(initialValue: RulesOverviewViewModel(apiClient: apiClient, zoneId: zoneId))
    }

    var body: some View {
        List {
            ForEach(RulesetPhaseCategory.allCases, id: \.rawValue) { category in
                Section(category.displayTitle) {
                    ForEach(category.phases) { phase in
                        phaseNavigationLink(phase: phase, category: category)
                    }
                }
            }

            Section(L10n.rulesLegacySection) {
                NavigationLink {
                    PageRuleListView(
                        repository: PageRuleRepository(apiClient: apiClient, zoneId: zoneId),
                        navigationZoomSourceID: .legacyPageRules,
                        navigationZoomNamespace: zoomNamespace
                    )
                } label: {
                    NativeNavigationRowLabel(
                        title: L10n.pageRulesTitle,
                        subtitle: L10n.rulesLegacyPageRulesHint,
                        systemImage: "arrow.triangle.branch",
                        tint: .secondary
                    )
                }
                .adaptiveMatchedTransitionSource(
                    id: RulesOverviewZoomSource.legacyPageRules,
                    in: zoomNamespace
                )
            }
        }
        .platformInsetGroupedListStyle()
        .adaptiveToolbarMinimization()
        .navigationTitle(L10n.rulesetsTitle)
        .platformNavigationTitleDisplayModeInline()
        .refreshable { await viewModel.refresh() }
        .task { await viewModel.load() }
        .overlay {
            if viewModel.isLoading && viewModel.phaseSummaries.isEmpty {
                ProgressView()
                    .frame(maxWidth: .infinity)
            }
        }
        .alert(L10n.error, isPresented: Binding(
            get: { viewModel.showError },
            set: { if !$0 { viewModel.showError = false } }
        )) {
            Button(L10n.ok) {}
        } message: {
            Text(viewModel.error?.localizedDescription ?? "")
        }
    }

    private func phaseNavigationLink(
        phase: RulesetPhase,
        category: RulesetPhaseCategory
    ) -> some View {
        let ruleCount = viewModel.phaseSummaries[category]?
            .first(where: { $0.phase == phase })?.ruleCount ?? 0
        let sourceID = RulesOverviewZoomSource.phase(phase.id)
        return NavigationLink {
            PhaseRulesListView(
                apiClient: apiClient,
                zoneId: zoneId,
                phase: phase,
                navigationZoomSourceID: sourceID,
                navigationZoomNamespace: zoomNamespace
            )
        } label: {
            phaseRow(phase: phase, category: category)
        }
        .adaptiveMatchedTransitionSource(id: sourceID, in: zoomNamespace)
        .modifier(OptionalBadge(count: ruleCount))
    }

    private func phaseRow(phase: RulesetPhase, category: RulesetPhaseCategory) -> some View {
        NativeNavigationRowLabel(
            title: phase.displayTitle,
            subtitle: phase.displaySubtitle,
            systemImage: phase.iconName,
            tint: iconColor(for: category)
        )
    }

    private func iconColor(for category: RulesetPhaseCategory) -> Color {
        switch category {
        case .security: .red
        case .traffic: .blue
        case .transform: .purple
        case .settings: .orange
        case .cache: .teal
        case .advanced: .indigo
        }
    }
}
#Preview("Rules Overview") {
    let previewAPIClient = CloudflareAPIClient()

    NavigationStack {
        RulesOverviewView(zoneId: "preview-zone-id", apiClient: previewAPIClient)
    }
    .environment(\.apiClient, previewAPIClient)
}
