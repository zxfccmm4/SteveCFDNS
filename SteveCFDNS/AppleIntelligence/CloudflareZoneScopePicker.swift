import SwiftUI

/// Compact Cloudflare domain scope picker mounted into `AssistantMacView`'s
/// `scopeToolbarContent` and `AssistantIOSView`'s `leadingComposerSettings`.
struct CloudflareZoneScopePicker: View {
    @Bindable var controller: CloudflareAssistantController

    private var currentScope: CloudflareTargetScope {
        controller.targetScope()
    }

    var body: some View {
        Menu {
            Button {
                controller.setTargetScope(.all)
            } label: {
                if case .all = currentScope {
                    Label(String(localized: "assistant.scope.all", defaultValue: "全部域名"), systemImage: "checkmark")
                } else {
                    Text(String(localized: "assistant.scope.all", defaultValue: "全部域名"))
                }
            }

            if controller.distinctAccountNames.count > 1 {
                Section(String(localized: "assistant.scope.accounts", defaultValue: "按账户")) {
                    ForEach(controller.distinctAccountNames, id: \.self) { accountName in
                        Button {
                            controller.setTargetScope(.account(accountName))
                        } label: {
                            if case .account(accountName) = currentScope {
                                Label(accountName, systemImage: "checkmark")
                            } else {
                                Text(accountName)
                            }
                        }
                    }
                }
            }

            if !controller.availableZones.isEmpty {
                Section(String(localized: "assistant.scope.zones", defaultValue: "指定域名")) {
                    ForEach(controller.availableZones) { zone in
                        let isSelected: Bool = {
                            if case .zones(let ids) = currentScope {
                                return ids.contains(zone.id)
                            }
                            return false
                        }()
                        Button {
                            controller.toggleScopedZone(zone.id)
                        } label: {
                            if isSelected {
                                Label(zone.name, systemImage: "checkmark")
                            } else {
                                Text(zone.name)
                            }
                        }
                    }
                }
            }
        } label: {
            HStack(spacing: 4) {
                Image(systemName: currentScope.isFiltered ? "line.3.horizontal.decrease.circle.fill" : "globe")
                    .font(.caption.weight(.medium))
                Text(controller.scopeDisplayLabel())
                    .font(.caption.weight(.medium))
                    .lineLimit(1)
            }
            .foregroundStyle(currentScope.isFiltered ? Color.accentColor : .secondary)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(
                Capsule().fill(
                    currentScope.isFiltered
                        ? Color.accentColor.opacity(0.14)
                        : Color.primary.opacity(0.06)
                )
            )
        }
        .buttonStyle(.plain)
        .help(String(localized: "assistant.scope.help", defaultValue: "限定当前对话操作的 Cloudflare 域名范围"))
    }
}
