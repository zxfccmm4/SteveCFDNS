import SwiftUI

struct MacDNSMultiSelectionInspectorView: View {
    let zone: Zone
    let records: [DNSRecord]
    let repository: DNSRecordRepository
    @Bindable var coordinator: MacWindowCoordinator

    private var proxyableRecords: [DNSRecord] {
        records.filter { $0.type.supportsProxy }
    }

    private var typeBreakdown: [(type: DNSRecordType, count: Int)] {
        MacDNSFilterEngine.presentRecordTypes(in: records)
    }

    var body: some View {
        Form {
            Section(String(localized: "mac.inspector.multi.summary", defaultValue: "批量选择摘要")) {
                LabeledContent(String(localized: "mac.inspector.multi.count", defaultValue: "已选记录")) {
                    Text("\(records.count)")
                        .font(.callout.monospacedDigit().weight(.semibold))
                }

                LabeledContent(String(localized: "mac.inspector.multi.proxyable", defaultValue: "支持代理")) {
                    Text("\(proxyableRecords.count)")
                        .font(.callout.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                ForEach(typeBreakdown, id: \.type) { item in
                    LabeledContent(item.type.rawValue) {
                        Text("\(item.count)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section(String(localized: "mac.inspector.multi.actions", defaultValue: "批量操作")) {
                if !proxyableRecords.isEmpty {
                    Button {
                        runBatchProxy(proxied: true)
                    } label: {
                        Label(
                            String(localized: "mac.dns.batchEnableProxy", defaultValue: "批量开启代理"),
                            systemImage: "cloud.fill"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(coordinator.batchOperationInProgress)

                    Button {
                        runBatchProxy(proxied: false)
                    } label: {
                        Label(
                            String(localized: "mac.dns.batchDisableProxy", defaultValue: "批量关闭代理"),
                            systemImage: "cloud"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .disabled(coordinator.batchOperationInProgress)
                }

                Button(role: .destructive) {
                    coordinator.pendingDeleteDNSRecords = (zone, records)
                } label: {
                    Label(
                        String(localized: "mac.dns.batchDeleteMenu", defaultValue: "删除选中的 \(records.count) 条记录"),
                        systemImage: "trash"
                    )
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .disabled(coordinator.batchOperationInProgress)

                Button(String(localized: "mac.batch.clearSelection", defaultValue: "取消选择")) {
                    coordinator.selectedDNSRecordIDs.removeAll()
                }
                .buttonStyle(.borderless)
                .frame(maxWidth: .infinity)
            }
        }
        .formStyle(.grouped)
    }

    private func runBatchProxy(proxied: Bool) {
        Task {
            coordinator.batchOperationInProgress = true
            let outcome = await repository.batchUpdateProxy(records: proxyableRecords, proxied: proxied)
            coordinator.batchOperationInProgress = false
            if outcome.failed == 0 {
                coordinator.showToast(
                    String(localized: "mac.dns.batchProxyDone", defaultValue: "已更新 \(outcome.succeeded) 条记录")
                )
            } else {
                coordinator.showToast(
                    outcome.firstErrorMessage ?? L10n.error,
                    systemImage: "exclamationmark.triangle.fill",
                    tone: .warning
                )
            }
        }
    }
}
