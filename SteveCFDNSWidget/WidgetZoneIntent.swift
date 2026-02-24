import AppIntents
import Foundation

// MARK: - LocalizedStringResource Bridge

/// Bridge from `String(localized:defaultValue:)` to `LocalizedStringResource` for AppIntents.
private extension LocalizedStringResource {
    init(_ key: String, defaultValue: String) {
        let localized = Bundle.main.localizedString(forKey: key, value: defaultValue, table: nil)
        self.init(stringLiteral: localized)
    }
}

enum WidgetTimeRange: Int, AppEnum {
    case day1 = 1
    case day7 = 7
    case day30 = 30

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: LocalizedStringResource("widget.timeRange", defaultValue: "时间范围"))
    }

    static var caseDisplayRepresentations: [WidgetTimeRange: DisplayRepresentation] {
        [
            .day1: DisplayRepresentation(title: LocalizedStringResource("widget.timeRange.1day", defaultValue: "1 天")),
            .day7: DisplayRepresentation(title: LocalizedStringResource("widget.timeRange.7days", defaultValue: "7 天")),
            .day30: DisplayRepresentation(title: LocalizedStringResource("widget.timeRange.30days", defaultValue: "30 天")),
        ]
    }
}

enum WidgetTopMetric: String, AppEnum {
    case requests
    case bandwidth

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: LocalizedStringResource("widget.topZonesMetric", defaultValue: "Top Zones 指标"))
    }

    static var caseDisplayRepresentations: [WidgetTopMetric: DisplayRepresentation] {
        [
            .requests: DisplayRepresentation(title: LocalizedStringResource("widget.metric.requests", defaultValue: "Requests")),
            .bandwidth: DisplayRepresentation(title: LocalizedStringResource("widget.metric.bandwidth", defaultValue: "Bandwidth")),
        ]
    }
}

struct SelectZoneIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource = LocalizedStringResource("widget.selectZone", defaultValue: "选择 Zone")
    static var description = IntentDescription(LocalizedStringResource("widget.selectZone.description", defaultValue: "为小组件选择一个 Cloudflare Zone"))

    @Parameter(title: LocalizedStringResource("widget.zone", defaultValue: "Zone"))
    var zone: WidgetZoneEntity?

    @Parameter(title: LocalizedStringResource("widget.timeRange", defaultValue: "时间范围"), default: .day7)
    var timeRange: WidgetTimeRange

    @Parameter(title: LocalizedStringResource("widget.topZonesMetric", defaultValue: "Top Zones 指标"), default: .requests)
    var topZoneMetric: WidgetTopMetric

    init() {}
}

struct WidgetZoneEntity: AppEntity, Identifiable {
    let id: String
    let name: String
    let accountLabel: String

    static var typeDisplayRepresentation = TypeDisplayRepresentation(name: LocalizedStringResource("widget.zone", defaultValue: "Zone"))
    static var defaultQuery = WidgetZoneQuery()

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(name)",
            subtitle: "\(accountLabel)"
        )
    }
}

struct WidgetZoneQuery: EntityStringQuery {
    func entities(for identifiers: [WidgetZoneEntity.ID]) async throws -> [WidgetZoneEntity] {
        let items = WidgetSharedStore.loadZoneCatalog()
        let mapped = Dictionary(uniqueKeysWithValues: items.map { ($0.zoneId, $0) })
        return identifiers.compactMap { id in
            guard let item = mapped[id] else { return nil }
            return item.toEntity
        }
    }

    func entities(matching string: String) async throws -> [WidgetZoneEntity] {
        let normalized = string.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else {
            return WidgetSharedStore.loadZoneCatalog().map(\.toEntity)
        }

        return WidgetSharedStore.loadZoneCatalog()
            .filter {
                $0.zoneName.localizedCaseInsensitiveContains(normalized)
                    || $0.accountLabel.localizedCaseInsensitiveContains(normalized)
            }
            .map(\.toEntity)
    }

    func suggestedEntities() async throws -> [WidgetZoneEntity] {
        WidgetSharedStore.loadZoneCatalog().map(\.toEntity)
    }

    func defaultResult() async -> WidgetZoneEntity? {
        WidgetSharedStore.loadZoneCatalog().first?.toEntity
    }
}

private extension WidgetZoneCatalogItem {
    var toEntity: WidgetZoneEntity {
        WidgetZoneEntity(id: zoneId, name: zoneName, accountLabel: accountLabel)
    }
}
