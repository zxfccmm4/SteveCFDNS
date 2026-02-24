import SwiftUI

struct SpecialThanksItem {
    let title: String
    let description: String
    let icon: String
    let isSystemIcon: Bool
    let url: String
    let color: Color
}

struct SocialItem {
    let title: String
    let description: String
    let icon: String
    let url: String
    let color: Color
}

struct AboutView: View {

    private struct RelatedAction: Identifiable {
        let id = UUID()
        let title: String
        let icon: String
        let url: String
    }

    private struct CapabilityItem: Identifiable {
        let id: String
        let title: String
        let subtitle: String
        let detail: String
        let highlights: [String]
        let actions: [RelatedAction]
        let icon: String
        let color: Color
    }

    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var showPrivacyPolicy = false
    @State private var isAnimatingLogo = false
    @State private var logoRotation: Double = 0
    @State private var appeared = false
    @State private var confettiCounter = 0

    private let socialItems = [
        SocialItem(
            title: L10n.About.followTwitter,
            description: L10n.About.getUpdates,
            icon: "symbol.twitter.icon",
            url: "https://twitter.com/st7evechou",
            color: Color(red: 29/255, green: 161/255, blue: 242/255)
        ),
        SocialItem(
            title: L10n.About.joinTelegram,
            description: L10n.About.chatCommunity,
            icon: "Telegramicon",
            url: "https://t.me/st7evee",
            color: Color(red: 0/255, green: 136/255, blue: 204/255)
        ),
        SocialItem(
            title: L10n.About.feedback,
            description: L10n.About.sendEmail,
            icon: "Mail",
            url: "mailto:zxfccmm@gmail.com?subject=Feedback%20for%20StevePinyin&body=Hello,%20I%20would%20like%20to%20share%20some%20feedback...",
            color: Color(red: 0 / 255, green: 136 / 255, blue: 204 / 255)
        )
    ]

    private let specialThanksItems = [
        SpecialThanksItem(
            title: "Cloudflare API",
            description: L10n.About.cloudflareAPIDesc,
            icon: "cloud.fill",
            isSystemIcon: true,
            url: "https://api.cloudflare.com/",
            color: .orange
        ),
        SpecialThanksItem(
            title: "SwiftUI",
            description: L10n.About.swiftuiDesc,
            icon: "swift",
            isSystemIcon: true,
            url: "https://developer.apple.com/xcode/swiftui/",
            color: .red
        ),
        SpecialThanksItem(
            title: "Keychain Services",
            description: L10n.About.keychainDesc,
            icon: "key.fill",
            isSystemIcon: true,
            url: "https://developer.apple.com/documentation/security/keychain_services",
            color: .purple
        ),
    ]

    private var capabilityItems: [CapabilityItem] {
        [
            .init(
                id: "dns",
                title: L10n.About.capabilityDNS,
                subtitle: L10n.About.capabilityDNSSubtitle,
                detail: L10n.About.capabilityDNSDetail,
                highlights: [L10n.About.capabilityDNSHighlight1, L10n.About.capabilityDNSHighlight2],
                actions: [
                    .init(title: L10n.About.openDocs, icon: "book", url: "https://developers.cloudflare.com/dns/manage-dns-records/reference/dns-record-types/"),
                    .init(title: L10n.About.openDashboard, icon: "safari", url: "https://dash.cloudflare.com/"),
                ],
                icon: "network",
                color: .blue
            ),
            .init(
                id: "ssl",
                title: L10n.About.capabilitySSL,
                subtitle: L10n.About.capabilitySSLSubtitle,
                detail: L10n.About.capabilitySSLDetail,
                highlights: [L10n.About.capabilitySSLHighlight1, L10n.About.capabilitySSLHighlight2],
                actions: [
                    .init(title: L10n.About.openDocs, icon: "book", url: "https://developers.cloudflare.com/ssl/"),
                    .init(title: L10n.About.openDashboard, icon: "safari", url: "https://dash.cloudflare.com/"),
                ],
                icon: "lock.shield",
                color: .indigo
            ),
            .init(
                id: "rules",
                title: L10n.About.capabilityRules,
                subtitle: L10n.About.capabilityRulesSubtitle,
                detail: L10n.About.capabilityRulesDetail,
                highlights: [L10n.About.capabilityRulesHighlight1, L10n.About.capabilityRulesHighlight2],
                actions: [
                    .init(title: L10n.About.openDocs, icon: "book", url: "https://developers.cloudflare.com/rules/"),
                    .init(title: L10n.About.openDashboard, icon: "safari", url: "https://dash.cloudflare.com/"),
                ],
                icon: "line.3.horizontal.decrease.circle",
                color: .orange
            ),
            .init(
                id: "workers",
                title: L10n.About.capabilityWorkers,
                subtitle: L10n.About.capabilityWorkersSubtitle,
                detail: L10n.About.capabilityWorkersDetail,
                highlights: [L10n.About.capabilityWorkersHighlight1, L10n.About.capabilityWorkersHighlight2],
                actions: [
                    .init(title: L10n.About.openDocs, icon: "book", url: "https://developers.cloudflare.com/workers/"),
                    .init(title: L10n.About.openDashboard, icon: "safari", url: "https://dash.cloudflare.com/"),
                ],
                icon: "shippingbox",
                color: .teal
            ),
            .init(
                id: "analytics",
                title: L10n.About.capabilityAnalytics,
                subtitle: L10n.About.capabilityAnalyticsSubtitle,
                detail: L10n.About.capabilityAnalyticsDetail,
                highlights: [L10n.About.capabilityAnalyticsHighlight1, L10n.About.capabilityAnalyticsHighlight2],
                actions: [
                    .init(title: L10n.About.openDocs, icon: "book", url: "https://developers.cloudflare.com/analytics/"),
                    .init(title: L10n.About.openDashboard, icon: "safari", url: "https://dash.cloudflare.com/"),
                ],
                icon: "chart.xyaxis.line",
                color: .pink
            ),
            .init(
                id: "permission",
                title: L10n.About.capabilityPermission,
                subtitle: L10n.About.capabilityPermissionSubtitle,
                detail: L10n.About.capabilityPermissionDetail,
                highlights: [L10n.About.capabilityPermissionHighlight1, L10n.About.capabilityPermissionHighlight2],
                actions: [
                    .init(title: L10n.About.openDocs, icon: "book", url: "https://developers.cloudflare.com/fundamentals/api/get-started/create-token/"),
                    .init(title: L10n.About.openDashboard, icon: "safari", url: "https://dash.cloudflare.com/profile/api-tokens"),
                ],
                icon: "checklist",
                color: .purple
            ),
        ]
    }

    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
    }

    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    private var introDelay: Double { reduceMotion ? 0 : 0.12 }

    var body: some View {
        ZStack {
            ScrollView {
                VStack(spacing: 0) {
                    headerSection
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 18)
                        .animation(.easeOut(duration: 0.36).delay(introDelay), value: appeared)

                    VStack(spacing: 20) {
                        capabilitySection
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 20)
                            .animation(.easeOut(duration: 0.36).delay(introDelay * 2), value: appeared)

                        contentSection(title: L10n.About.connect) {
                            VStack(spacing: 12) {
                                ForEach(socialItems.indices, id: \.self) { index in
                                    socialButton(for: socialItems[index], index: index)
                                }
                            }
                            .padding()
                            .background(RoundedRectangle(cornerRadius: 16).fill(Color.aboutSecondarySystemBackground))
                        }
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 22)
                        .animation(.easeOut(duration: 0.36).delay(introDelay * 3), value: appeared)

                        contentSection(title: L10n.About.specialThanks) {
                            VStack(spacing: 12) {
                                ForEach(specialThanksItems.indices, id: \.self) { index in
                                    specialThanksButton(for: specialThanksItems[index], index: index)
                                }
                            }
                            .padding()
                            .background(RoundedRectangle(cornerRadius: 16).fill(Color.aboutSecondarySystemBackground))
                        }
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 24)
                        .animation(.easeOut(duration: 0.36).delay(introDelay * 4), value: appeared)

                        contentSection(title: L10n.About.legal) {
                            VStack(spacing: 12) {
                                Button {
                                    showPrivacyPolicy = true
                                } label: {
                                    HStack(spacing: 16) {
                                        Image(systemName: "doc.text")
                                            .font(.system(size: 24))
                                            .foregroundStyle(.blue)
                                            .frame(width: 32, height: 32)

                                        Text(L10n.About.privacyPolicy)
                                            .font(.system(size: 16, weight: .medium))

                                        Spacer()

                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 14))
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .buttonStyle(.plain)

                                Text(L10n.About.dataPolicy)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                            .padding()
                            .background(RoundedRectangle(cornerRadius: 16).fill(Color.aboutSecondarySystemBackground))
                        }
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 26)
                        .animation(.easeOut(duration: 0.36).delay(introDelay * 5), value: appeared)

                        creditsButton
                            .padding()
                            .background(RoundedRectangle(cornerRadius: 16).fill(Color.aboutSecondarySystemBackground))
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 28)
                            .animation(.easeOut(duration: 0.36).delay(introDelay * 6), value: appeared)

                        Spacer().frame(height: 60)
                    }
                    .padding(.horizontal)
                    .padding(.top, 6)
                }
            }


        }
        .background(Color.aboutSystemGroupedBackground)
        .navigationTitle(L10n.About.title)
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showPrivacyPolicy) {
            NavigationStack {
                PrivacyPolicyView()
            }
            .presentationDetents([.medium, .large])
        }
        .task {
            appeared = true
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.5).repeatForever(autoreverses: true)) {
                isAnimatingLogo = true
            }
        }
    }

    private var headerSection: some View {
        VStack(spacing: 15) {
            appLogoContainer
                .padding(.top, 42)

            Text("SteveCFDNS")
                .font(.title2.bold())

            Text(L10n.About.subtitle)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Text(L10n.About.version(appVersion, buildNumber))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            Spacer().frame(height: 4)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal)
        .padding(.bottom, 16)
    }

    private var capabilitySection: some View {
        contentSection(title: L10n.About.capabilities) {
            ScrollView(.horizontal) {
                HStack(spacing: 12) {
                    ForEach(capabilityItems) { item in
                        capabilityCardLink(item)
                    }
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 16)
                .scrollTargetLayout()
            }
            .frame(height: 136)
            .scrollIndicators(.hidden)
            .contentMargins(.horizontal, 0, for: .scrollContent)
            .scrollTargetBehavior(.viewAligned)
        }
    }

    @ViewBuilder
    private func capabilityCardLink(_ item: CapabilityItem) -> some View {
        capabilityCard(item)
            .scrollTransition(.interactive, axis: .horizontal) { content, phase in
                content
                    .scaleEffect(phase.isIdentity ? 1.0 : 0.92)
                    .opacity(phase.isIdentity ? 1 : 0.92)
            }
    }

    @ViewBuilder
    private func capabilityDetailView(_ item: CapabilityItem) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 12) {
                    Image(systemName: item.icon)
                        .font(.system(size: 26, weight: .semibold))
                        .foregroundStyle(item.color)
                        .frame(width: 52, height: 52)
                        .background(item.color.opacity(0.14), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay {
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(item.color.opacity(0.25), lineWidth: 1)
                        }
                        .shadow(color: item.color.opacity(0.22), radius: 14, y: 4)

                    Text(item.title)
                        .font(.title3.bold())
                    Text(item.subtitle)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(14)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.aboutSecondarySystemBackground)
                )

                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.About.detailOverview)
                        .font(.headline)
                    Text(item.detail)
                        .font(.body)
                        .foregroundStyle(.primary)
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.About.detailHighlights)
                        .font(.headline)
                    ForEach(item.highlights, id: \.self) { highlight in
                        HStack(alignment: .top, spacing: 8) {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundStyle(item.color)
                                .font(.caption)
                                .padding(.top, 3)
                            Text(highlight)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 8) {
                    Text(L10n.About.detailActions)
                        .font(.headline)
                    ForEach(item.actions) { action in
                        Button {
                            guard let url = URL(string: action.url) else { return }
                            openURL(url)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: action.icon)
                                    .foregroundStyle(item.color)
                                    .frame(width: 20)
                                Text(action.title)
                                Spacer()
                                Image(systemName: "arrow.up.forward")
                                    .font(.caption)
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color.aboutSecondarySystemBackground)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Spacer(minLength: 0)
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .topLeading)
        }
        .background(Color.aboutSystemGroupedBackground)
        .navigationTitle(item.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func capabilityCard(_ item: CapabilityItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(
                        LinearGradient(
                            colors: [item.color.opacity(0.24), item.color.opacity(0.1)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .overlay(
                        Image(systemName: item.icon)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(item.color)
                    )
                    .frame(width: 34, height: 34)

                Text(item.title)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.primary)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                Spacer(minLength: 0)
            }

            Text(item.subtitle)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack {
                Capsule(style: .continuous)
                    .fill(item.color.opacity(0.55))
                    .frame(width: 22, height: 4)
                Spacer(minLength: 0)
            }
            .padding(.top, 2)
        }
        .padding(10)
        .frame(width: 138, height: 104)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color.aboutCardBackground,
                            Color.aboutCardBackground,
                            item.color.opacity(0.07),
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .shadow(color: Color.black.opacity(0.07), radius: 10, x: 0, y: 5)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.05), lineWidth: 1)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.white.opacity(0.32), lineWidth: 1)
                .blendMode(.plusLighter)
        )
    }

    private func contentSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.system(size: 20, weight: .bold))
                .padding(.horizontal)

            content()
        }
    }

    private func socialButton(for item: SocialItem, index: Int) -> some View {
        VStack {
            Button {
                if let url = URL(string: item.url) {
                    openURL(url)
                }
            } label: {
                HStack(spacing: 16) {
                    Image(item.icon)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 32, height: 32)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title)
                            .font(.system(size: 16, weight: .medium))

                        Text(item.description)
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "arrow.up.forward")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if index < socialItems.count - 1 {
                Rectangle()
                    .fill(Color(.separator))
                    .frame(height: 0.5)
                    .padding(.leading, 48)
            }
        }
    }

    private func specialThanksButton(for item: SpecialThanksItem, index: Int) -> some View {
        VStack {
            Button {
                if let url = URL(string: item.url) {
                    openURL(url)
                }
            } label: {
                HStack(spacing: 16) {
                    if item.isSystemIcon {
                        Image(systemName: item.icon)
                            .font(.system(size: 24))
                            .foregroundStyle(item.color)
                            .frame(width: 32, height: 32)
                    } else {
                        Group {
                            if item.icon == "github-mark" {
                                Image(colorScheme == .dark ? "github-mark-white" : "github-mark")
                                    .resizable()
                                    .scaledToFit()
                            } else {
                                Image(item.icon)
                                    .resizable()
                                    .scaledToFit()
                            }
                        }
                        .frame(width: 32, height: 32)
                        .foregroundStyle(item.color)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text(item.title)
                            .font(.system(size: 16, weight: .medium))

                        Text(item.description)
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    Image(systemName: "arrow.up.forward")
                        .font(.system(size: 14))
                        .foregroundStyle(.secondary)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if index < specialThanksItems.count - 1 {
                Rectangle()
                    .fill(Color(.separator))
                    .frame(height: 0.5)
                    .padding(.leading, 48)
            }
        }
    }

    private var creditsButton: some View {
        Button {
            confettiCounter += 1
            guard !reduceMotion else { return }
            withAnimation(.spring(duration: 0.45, bounce: 0.42)) {
                logoRotation += 12
            }
        } label: {
            HStack(spacing: 16) {
                Image(systemName: "heart.fill")
                    .font(.system(size: 24))
                    .foregroundStyle(.red)
                    .frame(width: 32, height: 32)

                VStack(alignment: .leading, spacing: 4) {
                    Text(L10n.About.madeBy)
                        .font(.system(size: 16, weight: .medium))

//                    Text(L10n.About.tapToShowLove)
//                        .font(.system(size: 13))
//                        .foregroundStyle(.secondary)
                }

                Spacer()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private var appLogoContainer: some View {
        Image("applogo")
            .resizable()
            .scaledToFit()
            .frame(width: 96, height: 96)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .gray.opacity(0.12), radius: 10, x: 0, y: 5)
            .rotation3DEffect(.degrees(isAnimatingLogo ? 3 : -3), axis: (x: 1, y: 1, z: 0))
            .scaleEffect(isAnimatingLogo ? 1.02 : 0.98)
            .rotationEffect(.degrees(logoRotation))
    }
}


private extension Color {
    static var aboutCardBackground: Color {
#if canImport(UIKit)
        Color(UIColor.secondarySystemGroupedBackground)
#else
        Color.white.opacity(0.12)
#endif
    }

    static var aboutSecondarySystemBackground: Color {
#if canImport(UIKit)
        Color(UIColor.secondarySystemBackground)
#else
        Color.gray.opacity(0.14)
#endif
    }

    static var aboutSystemGroupedBackground: Color {
#if canImport(UIKit)
        Color(UIColor.systemGroupedBackground)
#else
        Color.gray.opacity(0.08)
#endif
    }
}

#Preview {
    NavigationStack {
        AboutView()
    }
}
