import AppKit
import SwiftUI

struct MacAboutSettingsTab: View {
    private struct ExternalLinkItem: Identifiable {
        let id: String
        let title: String
        let systemImage: String
        let url: URL?
    }

    private let links: [ExternalLinkItem] = [
        .init(
            id: "privacy",
            title: L10n.settingsPrivacyPolicy,
            systemImage: "hand.raised",
            url: URL(string: "https://stevecfdns.surgeee.me/privacy")
        ),
        .init(
            id: "terms",
            title: String(localized: "mac.settings.about.terms", defaultValue: "服务条款"),
            systemImage: "doc.text",
            url: URL(string: "https://stevecfdns.surgeee.me/terms")
        ),
        .init(
            id: "dashboard",
            title: "Cloudflare Dashboard",
            systemImage: "safari",
            url: URL(string: "https://dash.cloudflare.com")
        ),
        .init(
            id: "tokens",
            title: "Cloudflare API Tokens",
            systemImage: "key",
            url: URL(string: "https://dash.cloudflare.com/profile/api-tokens")
        ),
    ]

    private var versionString: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    var body: some View {
        Form {
            Section {
                HStack(alignment: .center, spacing: 16) {
                    Image(nsImage: NSApplication.shared.applicationIconImage)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 68, height: 68)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("SteveCFDNS")
                            .font(.title3.weight(.semibold))

                        HStack(spacing: 8) {
                            MacStatusBadge(text: versionString, tone: .accent, monospaced: true)
                            if let bundleID = Bundle.main.bundleIdentifier {
                                MacStatusBadge(text: bundleID, tone: .neutral, monospaced: true)
                            }
                        }

                        Text(
                            String(
                                localized: "mac.settings.about.summary",
                                defaultValue: "原生 macOS Cloudflare 桌面管理工作台，覆盖 DNS、Rules、SSL/TLS、Analytics、Workers 与端侧智能助手。"
                            )
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.vertical, 4)
            }

            Section(String(localized: "mac.settings.about.links", defaultValue: "相关链接")) {
                ForEach(links) { item in
                    if let url = item.url {
                        Link(destination: url) {
                            HStack {
                                Label(item.title, systemImage: item.systemImage)
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .formStyle(.grouped)
    }
}
