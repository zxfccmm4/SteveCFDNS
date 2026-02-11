import SwiftUI

struct WorkerListView: View {

    @State private var viewModel: WorkerListViewModel

    init(repository: WorkerRepository) {
        _viewModel = State(initialValue: WorkerListViewModel(repository: repository))
    }

    var body: some View {
        List {
            if !viewModel.scripts.isEmpty {
                ForEach(viewModel.scripts) { script in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(script.name)
                            .font(.body.weight(.medium))
                            .lineLimit(1)

                        Text(script.id)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)

                        HStack(spacing: 12) {
                            Text(L10n.workersCreated(script.createdOn.formatted(date: .abbreviated, time: .shortened)))
                                .font(.caption2)
                                .foregroundStyle(.tertiary)

                            Text(L10n.workersUpdated(script.modifiedOn.formatted(date: .abbreviated, time: .shortened)))
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }

                        if let etag = script.etag, !etag.isEmpty {
                            Text(L10n.workersETag(etag))
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                                .lineLimit(1)
                        }
                    }
                    .padding(.vertical, 2)
                    .accessibilityElement(children: .combine)
                    .accessibilityLabel(L10n.workersA11y(script.name, script.createdOn.formatted(date: .abbreviated, time: .shortened)))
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
        .navigationTitle(L10n.workersTitle)
        .refreshable { await viewModel.refresh() }
        .overlay {
            if !viewModel.isLoading && viewModel.scripts.isEmpty {
                ContentUnavailableView(
                    L10n.workersEmpty,
                    systemImage: "hammer",
                    description: Text(L10n.workersEmptyHint)
                )
            }
        }
        .task {
            if viewModel.scripts.isEmpty {
                await viewModel.loadScripts()
            }
        }
        .safeAreaInset(edge: .bottom) {
            if viewModel.showError {
                ErrorBannerView(
                    message: viewModel.error?.localizedDescription ?? L10n.loadFailed,
                    actionTitle: L10n.retry,
                    action: { Task { await viewModel.loadScripts() } },
                    onDismiss: { viewModel.clearError() }
                )
            }
        }
    }
}
