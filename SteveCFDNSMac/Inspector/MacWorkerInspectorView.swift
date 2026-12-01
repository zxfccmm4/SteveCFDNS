import SwiftUI

struct MacWorkerInspectorView: View {
    let script: WorkerScript
    @Bindable var coordinator: MacWindowCoordinator

    var body: some View {
        Form {
            Section(L10n.workersTitle) {
                MacCopyableValueRow(
                    label: String(localized: "mac.workers.col.name", defaultValue: "脚本名称"),
                    value: script.name,
                    monospaced: false
                ) {
                    coordinator.showToast("\(L10n.copied): \(script.name)")
                }

                MacCopyableValueRow(label: "Script ID", value: script.id) {
                    coordinator.showToast("\(L10n.copied): \(script.id)")
                }

                if let etag = script.etag, !etag.isEmpty {
                    MacCopyableValueRow(label: "ETag", value: etag) {
                        coordinator.showToast("\(L10n.copied): ETag")
                    }
                }
            }

            Section(String(localized: "mac.inspector.timestamps", defaultValue: "时间记录")) {
                LabeledContent(String(localized: "mac.workers.col.created", defaultValue: "创建时间")) {
                    Text(script.createdOn.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }

                LabeledContent(L10n.zoneUpdatedAt) {
                    Text(script.modifiedOn.formatted(date: .abbreviated, time: .shortened))
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
        .formStyle(.grouped)
    }
}
