import SwiftUI

struct FirewallListView: View {

    @State private var viewModel: FirewallListViewModel

    init(repository: FirewallRepository) {
        _viewModel = State(initialValue: FirewallListViewModel(repository: repository))
    }

    var body: some View {
        List {
            if !viewModel.rules.isEmpty {
                ForEach(viewModel.rules) { rule in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text(rule.description ?? L10n.firewallNoDescription)
                                .font(.body)
                                .lineLimit(2)

                            Spacer()

                            Text(rule.actionDisplayName)
                                .font(.caption.bold())
                                .foregroundStyle(colorForAction(rule.actionColor))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(colorForAction(rule.actionColor).opacity(0.12))
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                        }

                        Text(rule.filter.expression)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(3)

                        HStack(spacing: 12) {
                            if let priority = rule.priority {
                                Text(L10n.firewallPriority(priority))
                                    .font(.caption2)
                                    .foregroundStyle(.tertiary)
                            }

                            Text(rule.paused ? L10n.firewallPaused : L10n.firewallRunning)
                                .font(.caption2)
                                .foregroundStyle(rule.paused ? .orange : .green)
                        }
                    }
                    .padding(.vertical, 2)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(L10n.firewallA11y(rule.description ?? L10n.firewallNoDescription, rule.actionDisplayName, rule.paused ? L10n.firewallPaused : L10n.firewallRunning))
                }
            }

            if viewModel.isLoading {
                HStack {
                    Spacer()
                    ProgressView()
                    Spacer()
                }
                .listRowSeparator(.hidden)
            }
        }
        .navigationTitle(L10n.firewallTitle)
        .refreshable { await viewModel.refresh() }
        .overlay {
            if !viewModel.isLoading && viewModel.rules.isEmpty {
                ContentUnavailableView(
                    L10n.firewallEmpty,
                    systemImage: "shield.slash",
                    description: Text(L10n.firewallEmptyHint)
                )
            }
        }
        .task {
            if viewModel.rules.isEmpty {
                await viewModel.loadRules()
            }
        }
        .safeAreaInset(edge: .bottom) {
            if viewModel.showError {
                ErrorBannerView(
                    message: viewModel.error?.localizedDescription ?? L10n.loadFailed,
                    actionTitle: L10n.retry,
                    action: { Task { await viewModel.loadRules() } },
                    onDismiss: { viewModel.clearError() }
                )
            }
        }
    }

    private func colorForAction(_ name: String) -> Color {
        switch name {
        case "red": .red
        case "orange": .orange
        case "green": .green
        case "blue": .blue
        case "purple": .purple
        default: .secondary
        }
    }
}
