import SwiftUI

struct RulesOverviewView: View {

    @Environment(\.apiClient) private var apiClient
    @State private var viewModel: RulesOverviewViewModel

    private let zoneId: String

    init(zoneId: String, apiClient: CloudflareAPIClient) {
        self.zoneId = zoneId
        _viewModel = State(initialValue: RulesOverviewViewModel(apiClient: apiClient, zoneId: zoneId))
    }

    var body: some View {
        List {
            ForEach(RulesetPhaseCategory.allCases, id: \.rawValue) { category in
                Section {
                    ForEach(category.phases) { phase in
                        NavigationLink {
                            PhaseRulesListView(
                                apiClient: apiClient,
                                zoneId: zoneId,
                                phase: phase
                            )
                        } label: {
                            phaseRow(phase: phase, category: category)
                        }
                    }
                } header: {
                    Label(category.displayTitle, systemImage: category.iconName)
                }
            }

            Section {
                NavigationLink {
                    PageRuleListView(
                        repository: PageRuleRepository(apiClient: apiClient, zoneId: zoneId)
                    )
                } label: {
                    Label {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack {
                                Text(L10n.pageRulesTitle)
                                Spacer()
                                Text(L10n.rulesLegacySection)
                                    .font(.caption2.bold())
                                    .foregroundStyle(.orange)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(.orange.opacity(0.12), in: Capsule())
                            }
                            Text(L10n.rulesLegacyPageRulesHint)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    } icon: {
                        Image(systemName: "arrow.triangle.branch")
                            .foregroundStyle(.orange)
                    }
                }
            } header: {
                Label(L10n.rulesLegacySection, systemImage: "clock.arrow.circlepath")
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle(L10n.rulesetsTitle)
        .refreshable { await viewModel.refresh() }
        .task { await viewModel.load() }
        .overlay {
            if viewModel.isLoading && viewModel.phaseSummaries.isEmpty {
                ProgressView()
            }
        }
    }

    private func phaseRow(phase: RulesetPhase, category: RulesetPhaseCategory) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(phase.displayTitle)
                    Spacer()
                    if let summaries = viewModel.phaseSummaries[category],
                       let summary = summaries.first(where: { $0.phase == phase }),
                       summary.ruleCount > 0 {
                        Text(L10n.rulesetsPhaseCount(summary.ruleCount))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Text(phase.displaySubtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        } icon: {
            Image(systemName: phase.iconName)
                .foregroundStyle(iconColor(for: category))
        }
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
