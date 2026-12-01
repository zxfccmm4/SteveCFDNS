import SwiftUI

struct WorkerListView: View {

    @State private var viewModel: WorkerListViewModel
    @State private var searchText = ""

    init(repository: WorkerRepository) {
        _viewModel = State(initialValue: WorkerListViewModel(repository: repository))
    }

    private var filteredScripts: [WorkerScript] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return viewModel.scripts }
        return viewModel.scripts.filter {
            $0.name.localizedCaseInsensitiveContains(query) || $0.id.localizedCaseInsensitiveContains(query)
        }
    }

    var body: some View {
        List {
            if !filteredScripts.isEmpty {
                Section {
                    ForEach(filteredScripts) { script in
                        HStack(spacing: 12) {
                            NativeFeatureIconBadge(systemName: "cpu.fill", tint: .orange)

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(alignment: .firstTextBaseline) {
                                    Text(script.name)
                                        .font(.body.weight(.medium))
                                        .foregroundStyle(.primary)
                                        .lineLimit(1)

                                    Spacer()

                                    if let etag = script.etag, !etag.isEmpty {
                                        StatusBadge(
                                            text: String(etag.prefix(7)),
                                            tint: .secondary
                                        )
                                    }
                                }

                                Text(L10n.workersUpdated(
                                    script.modifiedOn.formatted(date: .abbreviated, time: .shortened)
                                ))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                        }
                        .padding(.vertical, 2)
                        .accessibilityElement(children: .combine)
                        .accessibilityLabel(
                            L10n.workersA11y(
                                script.name,
                                script.modifiedOn.formatted(date: .abbreviated, time: .shortened)
                            )
                        )
                    }
                } header: {
                    Text("\(filteredScripts.count) Workers")
                        .font(.footnote)
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(filteredScripts.count)))
                        .textCase(nil)
                }
            }

            if viewModel.isLoading && filteredScripts.isEmpty {
                ProgressView()
                    .frame(maxWidth: .infinity)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
        }
        .platformInsetGroupedListStyle()
        .adaptiveToolbarMinimization()
        .navigationTitle(L10n.workersTitle)
        .platformNavigationTitleDisplayModeInline()
        .searchable(
            text: $searchText,
            prompt: String(localized: "workers.search.prompt", defaultValue: "搜索 Worker 脚本...")
        )
        .adaptiveSearchToolbarMinimize()
        .refreshable { await viewModel.refresh() }
        .overlay {
            if !viewModel.isLoading && filteredScripts.isEmpty && !viewModel.showError {
                if !searchText.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    ContentUnavailableView(
                        L10n.workersEmpty,
                        systemImage: "hammer",
                        description: Text(L10n.workersEmptyHint)
                    )
                }
            }
        }
        .task {
            if viewModel.scripts.isEmpty {
                await viewModel.loadScripts()
            }
        }
        .alert(L10n.error, isPresented: $viewModel.showError) {
            Button(L10n.retry) {
                Task { await viewModel.loadScripts() }
            }
            Button(L10n.cancel, role: .cancel) {
                viewModel.clearError()
            }
        } message: {
            Text(viewModel.error?.localizedDescription ?? L10n.loadFailed)
        }
    }
}
