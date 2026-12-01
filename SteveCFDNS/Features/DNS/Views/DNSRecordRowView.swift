import SwiftUI

struct DNSRecordRowView: View {
    let record: DNSRecord
    var zoomNamespace: Namespace.ID? = nil
    let onToggleProxy: () -> Void
    let onEdit: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onEdit) {
                HStack(alignment: .center, spacing: 12) {
                    recordTypeBadge

                    VStack(alignment: .leading, spacing: 3) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(shortName)
                                .font(.body.weight(.medium))
                                .foregroundStyle(.primary)
                                .lineLimit(1)

                            if record.ttl != 1 {
                                Text(record.ttlDisplay)
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(.tertiary)
                            }
                        }

                        Text(record.content)
                            .font(.subheadline.monospaced())
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)

                        if let comment = record.comment, !comment.isEmpty {
                            Text(comment)
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                                .lineLimit(1)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(
                Text(L10n.dnsA11yRecord(
                    record.type.rawValue,
                    shortName,
                    record.content,
                    record.proxied ? L10n.dnsA11yProxySuffix : ""
                ))
            )

            if record.type.supportsProxy {
                Button(action: onToggleProxy) {
                    Image(systemName: record.proxied ? "cloud.fill" : "cloud")
                        .font(.body)
                        .foregroundStyle(record.proxied ? Color.orange : Color.secondary.opacity(0.45))
                        .contentTransition(.symbolEffect(.replace))
                        .frame(
                            width: DesignTokens.Size.minimumTapTarget,
                            height: DesignTokens.Size.minimumTapTarget
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(record.proxied ? L10n.dnsProxyOn : L10n.dnsProxyOff)
                .accessibilityHint(L10n.dnsProxyHint)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .contain)
        .accessibilityAction(named: Text(L10n.dnsEditRecord)) {
            onEdit()
        }
        .adaptiveMatchedTransitionSource(id: record.id, in: zoomNamespace)
    }

    private var typeTint: Color {
        switch record.type {
        case .A: .blue
        case .AAAA: .indigo
        case .CNAME: .purple
        case .MX: .teal
        case .TXT: .secondary
        case .NS, .SRV, .CAA, .PTR: .orange
        default: .accentColor
        }
    }

    private var recordTypeBadge: some View {
        Text(record.type.rawValue)
            .font(.caption.monospaced().weight(.semibold))
            .foregroundStyle(typeTint)
            .frame(minWidth: 48)
            .padding(.horizontal, 6)
            .padding(.vertical, 5)
            .background(
                typeTint.opacity(0.12),
                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
            )
    }

    private var shortName: String {
        let name = record.name
        let zone = record.zoneName
        if name == zone { return "@" }
        if name.hasSuffix(".\(zone)") {
            return String(name.dropLast(zone.count + 1))
        }
        return name
    }
}
