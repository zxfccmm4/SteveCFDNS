import SwiftUI

/// One feature area described on the About screen.
struct AboutCapability: Identifiable, Hashable {
    let id: String
    let title: String
    let subtitle: String
    let detail: String
    let highlights: [String]
    let systemImage: String
    let tint: Color
    let docsURL: URL?
    let dashboardURL: URL?

    var links: [AboutLink] {
        [
            AboutLink(title: L10n.About.openDocs, icon: .symbol("book.fill", tint: .blue), url: docsURL),
            AboutLink(title: L10n.About.openDashboard, icon: .symbol("safari.fill", tint: .orange), url: dashboardURL)
        ]
    }

    private init(
        id: String,
        title: String,
        subtitle: String,
        detail: String,
        highlights: [String],
        systemImage: String,
        tint: Color,
        docs: String,
        dashboard: String = "https://dash.cloudflare.com/"
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.detail = detail
        self.highlights = highlights
        self.systemImage = systemImage
        self.tint = tint
        self.docsURL = URL(string: docs)
        self.dashboardURL = URL(string: dashboard)
    }

    static var all: [AboutCapability] {
        [
            AboutCapability(
                id: "dns",
                title: L10n.About.capabilityDNS,
                subtitle: L10n.About.capabilityDNSSubtitle,
                detail: L10n.About.capabilityDNSDetail,
                highlights: [L10n.About.capabilityDNSHighlight1, L10n.About.capabilityDNSHighlight2],
                systemImage: "network",
                tint: .blue,
                docs: "https://developers.cloudflare.com/dns/manage-dns-records/reference/dns-record-types/"
            ),
            AboutCapability(
                id: "ssl",
                title: L10n.About.capabilitySSL,
                subtitle: L10n.About.capabilitySSLSubtitle,
                detail: L10n.About.capabilitySSLDetail,
                highlights: [L10n.About.capabilitySSLHighlight1, L10n.About.capabilitySSLHighlight2],
                systemImage: "lock.shield.fill",
                tint: .green,
                docs: "https://developers.cloudflare.com/ssl/"
            ),
            AboutCapability(
                id: "rules",
                title: L10n.About.capabilityRules,
                subtitle: L10n.About.capabilityRulesSubtitle,
                detail: L10n.About.capabilityRulesDetail,
                highlights: [L10n.About.capabilityRulesHighlight1, L10n.About.capabilityRulesHighlight2],
                systemImage: "line.3.horizontal.decrease",
                tint: .indigo,
                docs: "https://developers.cloudflare.com/rules/"
            ),
            AboutCapability(
                id: "workers",
                title: L10n.About.capabilityWorkers,
                subtitle: L10n.About.capabilityWorkersSubtitle,
                detail: L10n.About.capabilityWorkersDetail,
                highlights: [L10n.About.capabilityWorkersHighlight1, L10n.About.capabilityWorkersHighlight2],
                systemImage: "shippingbox.fill",
                tint: .orange,
                docs: "https://developers.cloudflare.com/workers/"
            ),
            AboutCapability(
                id: "analytics",
                title: L10n.About.capabilityAnalytics,
                subtitle: L10n.About.capabilityAnalyticsSubtitle,
                detail: L10n.About.capabilityAnalyticsDetail,
                highlights: [L10n.About.capabilityAnalyticsHighlight1, L10n.About.capabilityAnalyticsHighlight2],
                systemImage: "chart.xyaxis.line",
                tint: .purple,
                docs: "https://developers.cloudflare.com/analytics/"
            ),
            AboutCapability(
                id: "permission",
                title: L10n.About.capabilityPermission,
                subtitle: L10n.About.capabilityPermissionSubtitle,
                detail: L10n.About.capabilityPermissionDetail,
                highlights: [L10n.About.capabilityPermissionHighlight1, L10n.About.capabilityPermissionHighlight2],
                systemImage: "checklist",
                tint: .teal,
                docs: "https://developers.cloudflare.com/fundamentals/api/get-started/create-token/",
                dashboard: "https://dash.cloudflare.com/profile/api-tokens"
            )
        ]
    }
}
