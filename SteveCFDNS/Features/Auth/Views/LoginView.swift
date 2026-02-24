import SwiftUI

// MARK: - Login View

struct LoginView: View {

    @Environment(AuthManager.self) private var authManager
    @Environment(\.apiClient) private var apiClient
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var viewModel = LoginViewModel()
    @State private var isAppearing = false
    @State private var showPermissionGuide = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    headerSection
                        .opacity(isAppearing ? 1 : 0)
                        .offset(y: transitionOffset(14))

                    formSection
                        .opacity(isAppearing ? 1 : 0)
                        .offset(y: transitionOffset(20))

                    submitSection
                        .opacity(isAppearing ? 1 : 0)
                        .offset(y: transitionOffset(24))

                    permissionHintSection
                        .opacity(isAppearing ? 1 : 0)
                        .offset(y: transitionOffset(28))
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 48)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .loginScrollEdge()
            .navigationTitle(L10n.loginTitle)
            .navigationBarTitleDisplayMode(.large)
            .alert(L10n.error, isPresented: $viewModel.showError) {
                Button(L10n.ok) {}
            } message: {
                Text(viewModel.errorMessage ?? "")
            }
            .sheet(isPresented: $showPermissionGuide) {
                PermissionGuideSheet()
            }
            .task {
                withAnimation(appearanceAnimation) {
                    isAppearing = true
                }
            }
        }
    }

    private var appearanceAnimation: Animation {
        reduceMotion ? .linear(duration: 0.01) : .spring(duration: 0.6, bounce: 0.3)
    }

    private func transitionOffset(_ value: CGFloat) -> CGFloat {
        if reduceMotion { return 0 }
        return isAppearing ? 0 : value
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(spacing: 14) {
            Image("applogo")
                .resizable()
                .scaledToFit()
                .frame(width: 88, height: 88)
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .shadow(color: .black.opacity(0.1), radius: 10, y: 4)

            VStack(spacing: 5) {
                Text("SteveCFDNS")
                    .font(.title2.bold())

                Text(L10n.loginSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.top, 20)
    }

    // MARK: - Form

    private var formSection: some View {
        VStack(spacing: 0) {
            // Token row
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.loginTokenLabel)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)

                SecureField(L10n.loginTokenPlaceholder, text: $viewModel.tokenInput)
                    .textFieldStyle(.plain)
                    .padding(14)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .textContentType(.password)
                    .autocorrectionDisabled()
                    #if os(iOS) || os(visionOS)
                    .textInputAutocapitalization(.never)
                    #endif
            }

            Spacer().frame(height: 18)

            // Note row
            VStack(alignment: .leading, spacing: 6) {
                Text(L10n.loginNoteLabel)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.leading, 4)

                TextField(L10n.loginNotePlaceholder, text: $viewModel.labelInput)
                    .textFieldStyle(.plain)
                    .padding(14)
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .autocorrectionDisabled()
            }
        }
    }

    // MARK: - Submit

    private var submitSection: some View {
        Button {
            Task {
                await viewModel.login(authManager: authManager, apiClient: apiClient)
            }
        } label: {
            Group {
                if viewModel.isLoading {
                    ProgressView()
                        .tint(.white)
                } else {
                    Text(L10n.loginSubmit)
                        .font(.body.weight(.semibold))
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
        }
        .loginSubmitStyle()
        .disabled(!viewModel.canSubmit)
        .accessibilityLabel(L10n.loginSubmit)
        .accessibilityHint(L10n.loginSubmitHint)
    }

    // MARK: - Permission Hint

    private var permissionHintSection: some View {
        VStack(spacing: 20) {
            // Required permissions card
            VStack(alignment: .leading, spacing: 14) {
                Label(L10n.loginPermissionSectionTitle, systemImage: "checkmark.shield")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                WrappingHStack(spacing: 8, lineSpacing: 10) {
                    ForEach(LoginPermissionTag.required, id: \.name) { tag in
                        permissionTag(tag.name, color: .orange, icon: tag.icon)
                    }
                }

                Text(L10n.loginPermissionSectionFooter)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            // Optional permissions card
            VStack(alignment: .leading, spacing: 14) {
                Label(L10n.loginPermissionOptionalTitle, systemImage: "plus.circle")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                WrappingHStack(spacing: 8, lineSpacing: 10) {
                    ForEach(LoginPermissionTag.optional, id: \.name) { tag in
                        permissionTag(tag.name, color: .blue, icon: tag.icon)
                    }
                }

                Text(L10n.loginPermissionOptionalFooter)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

            // Help link
            Button {
                showPermissionGuide = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "questionmark.circle.fill")
                        .font(.body)
                    Text(L10n.loginHelpTitle)
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.tertiary)
                }
                .foregroundStyle(Color.accentColor)
                .padding(16)
                .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
            .buttonStyle(.plain)
        }
    }

    private func permissionTag(_ text: String, color: Color, icon: String) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.caption2)
            Text(text)
                .font(.caption)
                .fontWeight(.medium)
        }
        .foregroundStyle(color)
        .padding(.horizontal, 12)
        .padding(.vertical, 7)
        .background(color.opacity(0.1), in: Capsule(style: .continuous))
    }
}

// MARK: - Permission Tag Data

private struct LoginPermissionTag {
    let name: String
    let icon: String

    static let required: [LoginPermissionTag] = [
        .init(name: "Zone Read", icon: "globe"),
        .init(name: "DNS Edit", icon: "server.rack"),
        .init(name: "Zone Settings Read", icon: "lock.shield"),
        .init(name: "Analytics Read", icon: "chart.bar"),
    ]

    static let optional: [LoginPermissionTag] = [
        .init(name: "API Tokens Read", icon: "key"),
        .init(name: "Cache Purge", icon: "arrow.triangle.2.circlepath"),
        .init(name: "Page Rules Read", icon: "doc.text"),
    ]
}

// MARK: - Permission Item (for Sheet)

private struct LoginPermissionItem: Identifiable {
    let id: String
    let icon: String
    let permission: String
    let description: String

    static let required: [LoginPermissionItem] = [
        .init(id: "zone.read", icon: "globe", permission: "Zone — Read", description: "Zone 列表读取，App 核心入口"),
        .init(id: "dns.edit", icon: "server.rack", permission: "DNS — Edit", description: "DNS 记录增删改查"),
        .init(id: "zone.settings.read", icon: "lock.shield", permission: "Zone Settings — Read", description: "读取 SSL/TLS 等安全设置"),
        .init(id: "analytics.read", icon: "chart.bar", permission: "Analytics — Read", description: "流量统计与 Widget 数据"),
    ]

    static let optional: [LoginPermissionItem] = [
        .init(id: "api.tokens.read", icon: "key", permission: "API Tokens — Read", description: "权限自检与 Zone 范围识别"),
        .init(id: "cache.purge", icon: "arrow.triangle.2.circlepath", permission: "Cache Purge — Purge", description: "快捷指令与 Zone 缓存清理"),
        .init(id: "page.rules.read", icon: "doc.text", permission: "Page Rules — Read", description: "Page Rules 列表与管理"),
        .init(id: "rules.read", icon: "shield.lefthalf.filled", permission: "Origin/Config/Transform Rules — Read", description: "各 Phase Rulesets 读取"),
    ]
}

// MARK: - Wrapping HStack

private struct WrappingHStack: Layout {
    var spacing: CGFloat
    var lineSpacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = layout(proposal: proposal, subviews: subviews)
        return result.size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = layout(proposal: proposal, subviews: subviews)
        for (index, position) in result.positions.enumerated() {
            subviews[index].place(at: CGPoint(x: bounds.minX + position.x, y: bounds.minY + position.y), proposal: .unspecified)
        }
    }

    private func layout(proposal: ProposedViewSize, subviews: Subviews) -> (size: CGSize, positions: [CGPoint]) {
        let maxWidth = proposal.width ?? .infinity
        var positions: [CGPoint] = []
        var currentX: CGFloat = 0
        var currentY: CGFloat = 0
        var lineHeight: CGFloat = 0
        var maxX: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)

            if currentX + size.width > maxWidth, currentX > 0 {
                currentX = 0
                currentY += lineHeight + lineSpacing
                lineHeight = 0
            }

            positions.append(CGPoint(x: currentX, y: currentY))
            lineHeight = max(lineHeight, size.height)
            currentX += size.width + spacing
            maxX = max(maxX, currentX - spacing)
        }

        return (CGSize(width: maxX, height: currentY + lineHeight), positions)
    }
}

// MARK: - Permission Guide Sheet

private struct PermissionGuideSheet: View {

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    private let steps = [
        (icon: "1.circle.fill", text: L10n.loginStep1),
        (icon: "2.circle.fill", text: L10n.loginStep2),
        (icon: "3.circle.fill", text: L10n.loginStep3),
        (icon: "4.circle.fill", text: L10n.loginStep4),
        (icon: "5.circle.fill", text: L10n.loginStep5),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 24) {
                    // Hero
                    VStack(spacing: 10) {
                        Image(systemName: "key.viewfinder")
                            .font(.system(size: 44))
                            .foregroundStyle(Color.accentColor)

                        Text(L10n.loginHelpTitle)
                            .font(.title3.bold())

                        Text(L10n.loginHelpStep)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 8)

                    // Steps
                    VStack(spacing: 0) {
                        ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                            if index > 0 {
                                Divider().padding(.leading, 52)
                            }
                            HStack(spacing: 14) {
                                Image(systemName: step.icon)
                                    .font(.title3)
                                    .foregroundStyle(Color.accentColor)
                                    .frame(width: 28)

                                Text(step.text)
                                    .font(.body)
                            }
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 14)
                        }
                    }
                    .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))

                    // Required permissions
                    permissionGroup(
                        title: L10n.loginPermissionSectionTitle,
                        icon: "exclamationmark.circle.fill",
                        color: .orange,
                        items: LoginPermissionItem.required
                    )

                    // Optional permissions
                    permissionGroup(
                        title: L10n.loginPermissionOptionalTitle,
                        icon: "plus.circle.fill",
                        color: .blue,
                        items: LoginPermissionItem.optional
                    )

                    // CTA
                    Button {
                        if let url = URL(string: "https://dash.cloudflare.com/profile/api-tokens") {
                            openURL(url)
                        }
                    } label: {
                        HStack {
                            Label(L10n.loginCreateTokenButton, systemImage: "arrow.up.right.square")
                                .font(.body.weight(.semibold))
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.caption.weight(.bold))
                        }
                        .padding(16)
                        .foregroundStyle(.white)
                        .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 40)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L10n.done) { dismiss() }
                }
            }
        }
    }

    private func permissionGroup(title: String, icon: String, color: Color, items: [LoginPermissionItem]) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundStyle(color)
                Text(title)
                    .font(.subheadline.weight(.semibold))
            }
            .padding(.horizontal, 16)
            .padding(.top, 14)
            .padding(.bottom, 10)

            ForEach(items) { item in
                if item.id != items.first?.id {
                    Divider().padding(.leading, 56)
                }
                HStack(spacing: 14) {
                    Image(systemName: item.icon)
                        .font(.body)
                        .foregroundStyle(color)
                        .frame(width: 26)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(item.permission)
                            .font(.body.weight(.medium))
                        Text(item.description)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
            }
        }
        .background(Color(uiColor: .secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

// MARK: - Adaptive Extensions

private extension View {

    @ViewBuilder
    func loginScrollEdge() -> some View {
        if #available(iOS 26, *) {
            self.scrollEdgeEffectStyle(.soft, for: .top)
        } else {
            self
        }
    }

    @ViewBuilder
    func loginSubmitStyle() -> some View {
        if #available(iOS 26, *) {
            self.buttonStyle(.glassProminent)
        } else {
            self.buttonStyle(.borderedProminent)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
    }
}

#Preview("Login") {
    LoginView()
        .environment(AuthManager())
}
