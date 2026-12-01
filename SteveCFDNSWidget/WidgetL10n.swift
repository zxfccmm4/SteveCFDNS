import Foundation

enum WidgetL10n {
    // MARK: - Widget Configuration
    
    static var selectZone: String {
        String(localized: "widget.selectZone", defaultValue: "选择 Zone")
    }
    
    static var selectZoneDescription: String {
        String(localized: "widget.selectZone.description", defaultValue: "为小组件选择一个 Cloudflare Zone")
    }
    
    static var timeRange: String {
        String(localized: "widget.timeRange", defaultValue: "时间范围")
    }
    
    static var topZonesMetric: String {
        String(localized: "widget.topZonesMetric", defaultValue: "Top Zones 指标")
    }
    
    static var zone: String {
        String(localized: "widget.zone", defaultValue: "Zone")
    }
    
    static var timeRange1Day: String {
        String(localized: "widget.timeRange.1day", defaultValue: "1 天")
    }
    
    static var timeRange7Days: String {
        String(localized: "widget.timeRange.7days", defaultValue: "7 天")
    }
    
    static var timeRange30Days: String {
        String(localized: "widget.timeRange.30days", defaultValue: "30 天")
    }

    // MARK: - Shared Formatting
    
    static func shortDays(_ days: Int) -> String {
        String(
            format: String(localized: "widget.days.short", defaultValue: "%lldD"),
            locale: Locale.current,
            Int64(days)
        )
    }
    
    static func zoneCount(_ count: Int) -> String {
        String(
            format: String(localized: "widget.zoneCount", defaultValue: "%lld zones"),
            locale: Locale.current,
            Int64(count)
        )
    }
    
    static var brandCloudflare: String {
        String(localized: "widget.brand.cloudflare", defaultValue: "Cloudflare")
    }

    static var metricRequests: String {
        String(localized: "widget.metric.requests", defaultValue: "Requests")
    }
    
    static var metricBandwidth: String {
        String(localized: "widget.metric.bandwidth", defaultValue: "Bandwidth")
    }
    
    // MARK: - Widget Display Names & Descriptions
    
    static var trafficOverviewTitle: String {
        String(localized: "widget.trafficOverview.title", defaultValue: "Traffic Overview")
    }
    
    static var trafficOverviewDescription: String {
        String(localized: "widget.trafficOverview.description", defaultValue: "显示所选 Zone 在 1/7/30 天范围内的请求趋势")
    }
    
    static var zoneStatusTitle: String {
        String(localized: "widget.zoneStatus.title", defaultValue: "Zone Status")
    }
    
    static var zoneStatusDescription: String {
        String(localized: "widget.zoneStatus.description", defaultValue: "显示所选 Zone 的当前状态")
    }
    
    static var trafficMetricsTitle: String {
        String(localized: "widget.trafficMetrics.title", defaultValue: "Traffic Metrics")
    }
    
    static var trafficMetricsDescription: String {
        String(localized: "widget.trafficMetrics.description", defaultValue: "显示所选 Zone 在 1/7/30 天范围内的四项流量指标")
    }
    
    // MARK: - Traffic Metrics Labels
    
    static var labelRequests: String {
        String(localized: "widget.label.requests", defaultValue: "requests")
    }
    
    static var labelPV: String {
        String(localized: "widget.label.pv", defaultValue: "PV")
    }
    
    static var labelUV: String {
        String(localized: "widget.label.uv", defaultValue: "UV")
    }
    
    static var labelBW: String {
        String(localized: "widget.label.bw", defaultValue: "BW")
    }
    
    static var labelReq: String {
        String(localized: "widget.label.req", defaultValue: "req")
    }
    
    static var labelRequests2: String {
        String(localized: "widget.label.requests2", defaultValue: "Requests")
    }
    
    static var labelPageViews: String {
        String(localized: "widget.label.pageViews", defaultValue: "Page Views")
    }
    
    static var labelVisitors: String {
        String(localized: "widget.label.visitors", defaultValue: "访客峰值")
    }
    
    static var labelBandwidth2: String {
        String(localized: "widget.label.bandwidth2", defaultValue: "Bandwidth")
    }
    
    static var topRequests: String {
        String(localized: "widget.topRequests", defaultValue: "Top Requests")
    }
    
    static var topBandwidth: String {
        String(localized: "widget.topBandwidth", defaultValue: "Top Bandwidth")
    }
    
    // MARK: - Status Messages
    
    static var statusNotConfigured: String {
        String(localized: "widget.status.notConfigured", defaultValue: "未配置")
    }
    
    static var statusNoData: String {
        String(localized: "widget.status.noData", defaultValue: "暂无流量数据")
    }
    
    static var statusSynced: String {
        String(localized: "widget.status.synced", defaultValue: "已同步")
    }
    
    static var statusPleaseConfigureZone: String {
        String(localized: "widget.status.pleaseConfigureZone", defaultValue: "请先配置 Zone")
    }
    
    static var statusNoZoneStatus: String {
        String(localized: "widget.status.noZoneStatus", defaultValue: "暂无状态")
    }
    
    static var statusZoneNotSelected: String {
        String(localized: "widget.status.zoneNotSelected", defaultValue: "未选择 Zone")
    }
    
    static var statusNoZoneData: String {
        String(localized: "widget.status.noZoneData", defaultValue: "暂无可用 Zone 数据")
    }
    
    static var statusDataStale: String {
        String(localized: "widget.status.dataStale", defaultValue: "数据可能过期")
    }

    static func rankPrefix(_ rank: Int) -> String {
        String(
            format: String(localized: "widget.rank.prefix", defaultValue: "#%lld"),
            locale: Locale.current,
            Int64(rank)
        )
    }

    // MARK: - Traffic Trend Widget

    static var trafficTrendTitle: String {
        String(localized: "widget.trafficTrend.title", defaultValue: "Traffic Trend")
    }

    static var trafficTrendDescription: String {
        String(localized: "widget.trafficTrend.description", defaultValue: "显示流量趋势变化百分比")
    }

    // MARK: - Zone Health Widget

    static var zoneHealthTitle: String {
        String(localized: "widget.zoneHealth.title", defaultValue: "Zone Health")
    }

    static var zoneHealthDescription: String {
        String(localized: "widget.zoneHealth.description", defaultValue: "以活动环展示 Zone 的请求、访客和带宽")
    }

    // MARK: - Zone Monitor Widget

    static var zoneMonitorTitle: String {
        String(localized: "widget.zoneMonitor.title", defaultValue: "Zone Monitor")
    }

    static var zoneMonitorDescription: String {
        String(localized: "widget.zoneMonitor.description", defaultValue: "实时监控风格展示 Zone 状态与流量")
    }

    static var zoneMonitorLive: String {
        String(localized: "widget.zoneMonitor.live", defaultValue: "LIVE")
    }

    // MARK: - Multi-Zone Compare Widget

    static var multiZoneTitle: String {
        String(localized: "widget.multiZone.title", defaultValue: "Multi-Zone")
    }

    static var multiZoneDescription: String {
        String(localized: "widget.multiZone.description", defaultValue: "对比所有 Zone 的流量数据")
    }

    // MARK: - Zone Highlight Widget

    static var zoneHighlightTitle: String {
        String(localized: "widget.zoneHighlight.title", defaultValue: "Zone Highlight")
    }

    static var zoneHighlightDescription: String {
        String(localized: "widget.zoneHighlight.description", defaultValue: "Cloudflare 品牌风格的流量概览")
    }
}
