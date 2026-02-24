import StoreKit
import SwiftUI

// MARK: - Carousel Data Model

private struct CarouselItem: Identifiable {
    let id: String
    let colors: [Color]
    let icon: String

    init(colors: [Color], icon: String, suffix: String = "") {
        self.id = icon + suffix
        self.colors = colors
        self.icon = icon
    }
}

// MARK: - Gradient Carousel Card

private struct GradientCarouselCard: View {
    let colors: [Color]
    let icon: String
    static let itemSize = CGSize(width: 120, height: 120)

    var body: some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: Self.itemSize.width, height: Self.itemSize.height)
            .overlay {
                Image(systemName: icon)
                    .font(.system(size: 28))
                    .foregroundStyle(.white.opacity(0.4))
            }
            .compositingGroup()
            .shadow(color: .black.opacity(0.3), radius: 2, y: 2)
    }
}

// MARK: - Infinite Carousel Row (iOS 17 compatible)

private struct InfiniteCarouselRow: View {
    let items: [CarouselItem]
    let velocity: CGFloat
    let reduceMotion: Bool

    private let itemWidth: CGFloat = GradientCarouselCard.itemSize.width + 8
    private var singleSetWidth: CGFloat { itemWidth * CGFloat(items.count) }
    private var tripleItems: [CarouselItem] {
        (0..<3).flatMap { copy in
            items.enumerated().map { idx, item in
                CarouselItem(colors: item.colors, icon: item.icon, suffix: "_\(copy)_\(idx)")
            }
        }
    }

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            let elapsed = timeline.date.timeIntervalSinceReferenceDate
            let rawOffset = CGFloat(elapsed) * velocity * 60
            let normalised = rawOffset.truncatingRemainder(dividingBy: singleSetWidth)

            HStack(spacing: 8) {
                ForEach(tripleItems) { item in
                    GradientCarouselCard(colors: item.colors, icon: item.icon)
                }
            }
            .offset(x: -normalised)
        }
        .frame(height: GradientCarouselCard.itemSize.height)
        .clipped()
    }
}

// MARK: - Shimmer Border Modifier

private struct ShimmerBorderModifier: ViewModifier {
    let isActive: Bool
    let reduceMotion: Bool
    @State private var shimmerOffset: CGFloat = -200

    func body(content: Content) -> some View {
        content
            .overlay {
                if isActive {
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .strokeBorder(shimmerGradient, lineWidth: 2)
                        .allowsHitTesting(false)
                }
            }
            .onAppear {
                guard isActive, !reduceMotion else { return }
                startShimmer()
            }
            .onChange(of: isActive) { _, newValue in
                guard !reduceMotion else { return }
                if newValue { startShimmer() }
            }
    }

    private func startShimmer() {
        shimmerOffset = -200
        withAnimation(.linear(duration: 4.0).repeatForever(autoreverses: false)) {
            shimmerOffset = 200
        }
    }

    private var shimmerGradient: LinearGradient {
        LinearGradient(
            colors: [.orange, .yellow, .orange.opacity(0.6), .orange],
            startPoint: UnitPoint(x: shimmerOffset / 200, y: 0),
            endPoint: UnitPoint(x: (shimmerOffset + 200) / 200, y: 0)
        )
    }

}

// MARK: - PaywallView

struct PaywallView: View {

    @Environment(StoreManager.self) private var storeManager
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selectedProduct: Product?
    @State private var isPurchasing = false
    @State private var showError = false
    @State private var errorText = ""
    @State private var showManageSubscription = false
    @State private var isAppearing = false

    private static let accentGradient = LinearGradient(
        colors: [.orange, .yellow],
        startPoint: .leading,
        endPoint: .trailing
    )

    // MARK: - Carousel Data

    private static let carouselRows: [[CarouselItem]] = {
        let base: [(colors: [Color], icon: String)] = [
            ([.indigo, .purple], "person.2.fill"),
            ([.blue, .cyan], "chart.bar.fill"),
            ([.purple, .pink], "square.grid.2x2.fill"),
            ([.green, .mint], "arrow.up.arrow.down.circle.fill"),
            ([.orange, .yellow], "link.badge.plus"),
            ([.red, .orange], "shield.lefthalf.filled"),
            ([.cyan, .blue], "mic.fill"),
            ([.pink, .purple], "sparkles"),
        ]
        let row1 = base.map { CarouselItem(colors: $0.colors, icon: $0.icon) }
        let row2 = base.reversed().map { CarouselItem(colors: $0.colors, icon: $0.icon) }
        let row3 = (base.dropFirst(4) + base.prefix(4)).map { CarouselItem(colors: $0.colors, icon: $0.icon) }
        return [row1, row2, row3]
    }()

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                // Layer 1: Carousel background
                carouselBackground

                // Layer 2: Dark gradient overlay
                backgroundGradient

                // Layer 3: Scrollable content
                ScrollView {
                    VStack(spacing: 0) {
                        Spacer(minLength: UIScreen.main.bounds.height * 0.18)

                        heroSection
                            .opacity(isAppearing ? 1 : 0)
                            .offset(y: transitionOffset(14))

                        featureList
                            .padding(.top, 20)
                            .opacity(isAppearing ? 1 : 0)
                            .offset(y: transitionOffset(20))

                        planSection
                            .padding(.top, 24)
                            .opacity(isAppearing ? 1 : 0)
                            .offset(y: transitionOffset(26))
                    }
                    .padding(.bottom, 200)
                }
                .scrollIndicators(.hidden)

                // Layer 4: Sticky CTA bar
                ctaBar
            }
            .background(.black)
            .preferredColorScheme(.dark)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    if storeManager.isPro && !storeManager.isLifetime {
                        Button(L10n.proManageSubscription) {
                            showManageSubscription = true
                        }
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                    } else {
                        Button(L10n.proRestorePurchases) {
                            Task { await restorePurchases() }
                        }
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.8))
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { dismiss() } label: {
                        Image(systemName: "xmark")
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(.white.opacity(0.6))
                            .font(.callout)
                    }
                }
            }
            .toolbarBackground(.hidden, for: .navigationBar)
            .task {
                if storeManager.products.isEmpty {
                    await storeManager.loadProducts()
                }
                await storeManager.checkIntroEligibility()
                ensureSelectedProduct()
                withAnimation(appearanceAnimation) {
                    isAppearing = true
                }
            }
            .onChange(of: storeManager.products.count) { _, _ in
                ensureSelectedProduct()
            }
            .alert(L10n.error, isPresented: $showError) {
                Button(L10n.ok) {}
            } message: {
                Text(errorText)
            }
            .manageSubscriptionsSheet(isPresented: $showManageSubscription)
        }
    }

    // MARK: - Carousel Background

    private var carouselBackground: some View {
        VStack(spacing: 8) {
            InfiniteCarouselRow(items: Self.carouselRows[0], velocity: 0.5, reduceMotion: reduceMotion)
            InfiniteCarouselRow(items: Self.carouselRows[1], velocity: -0.25, reduceMotion: reduceMotion)
            InfiniteCarouselRow(items: Self.carouselRows[2], velocity: 0.3, reduceMotion: reduceMotion)
            Spacer()
        }
        .rotationEffect(.degrees(-10))
        .opacity(reduceMotion ? 0.3 : 1.0)
    }

    private var backgroundGradient: some View {
        LinearGradient(
            colors: [.clear, .black.opacity(0.9), .black],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }

    // MARK: - Hero

    private var heroSection: some View {
        VStack(spacing: 8) {
            Text("SteveCFDNS")
                .foregroundStyle(Self.accentGradient)
                .font(.system(.largeTitle, design: .serif, weight: .bold))
                .multilineTextAlignment(.center)

            Text("Pro")
                .foregroundStyle(.white)
                .font(.system(.largeTitle, weight: .bold))
                .multilineTextAlignment(.center)

            Text(splashCaption)
                .font(.subheadline)
                .foregroundStyle(.gray)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 24)
    }

    // MARK: - Feature List (2-column grid)

    private var featureList: some View {
        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
            ForEach(ProFeature.allCases) { feature in
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(feature.color)
                    Text(feature.title)
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.9))
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
            }
        }
        .padding(.horizontal, 20)
    }

    // MARK: - Plans

    private var planSection: some View {
        VStack(spacing: 10) {
            if storeManager.isLifetime {
                lifetimeUnlockedBanner
            } else {
                let hPad: CGFloat = 16
                let spacing: CGFloat = 8
                let count = CGFloat(max(orderedProducts.count, 1))
                let totalWidth = UIScreen.main.bounds.width - hPad * 2
                let cardW = (totalWidth - spacing * (count - 1)) / count

                HStack(alignment: .top, spacing: spacing) {
                    ForEach(orderedProducts, id: \.id) { product in
                        darkPlanCard(for: product, cardWidth: cardW)
                    }
                }
                .padding(.horizontal, hPad)
            }
        }
    }

    private var lifetimeUnlockedBanner: some View {
        VStack(spacing: 12) {
            Image(systemName: "crown.fill")
                .font(.system(size: 32))
                .foregroundStyle(Self.accentGradient)

            Text(L10n.proAllFeaturesUnlocked)
                .font(.title3.bold())
                .foregroundStyle(.white)

            Text(L10n.proAllFeaturesUnlockedSubtitle)
                .font(.subheadline)
                .foregroundStyle(.gray)
                .multilineTextAlignment(.center)
        }
        .padding(24)
        .frame(maxWidth: .infinity)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.green.opacity(0.3), lineWidth: 1)
        )
        .padding(.horizontal, 20)
    }

    private func darkPlanCard(for product: Product, cardWidth: CGFloat) -> some View {
        let isCurrent = product.id == currentProductID
        let canUpgrade = storeManager.isPro && isUpgrade(product)
        let isLowerTier = storeManager.isPro && !isCurrent && !isUpgrade(product)
        let isSelected = product.id == selectedProduct?.id
        let isRecommended = product.id == StoreManager.proYearlyID

        return Button {
            guard !isCurrent, !isLowerTier else { return }
            withAnimation(.easeInOut(duration: 0.2)) {
                selectedProduct = product
            }
            HapticFeedback.selection()
        } label: {
            VStack(spacing: 8) {
                // Badge pill
                if let badge = planBadge(for: product, isCurrent: isCurrent, canUpgrade: canUpgrade, isRecommended: isRecommended) {
                    Text(badge.text)
                        .font(.caption2.bold())
                        .textCase(.uppercase)
                        .foregroundStyle(.black)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(.white))
                } else if !storeManager.isPro,
                          storeManager.isEligibleForIntroOffer(product.id),
                          let days = storeManager.introOfferDays(for: product) {
                    Text(L10n.proTrialBadge(days))
                        .font(.caption2.bold())
                        .foregroundStyle(.black)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Capsule().fill(.green))
                } else {
                    Text(" ")
                        .font(.caption2.bold())
                        .padding(.vertical, 2)
                        .hidden()
                }

                Text(localizedProductName(for: product))
                    .font(.caption.bold())
                    .foregroundStyle(isLowerTier ? .gray : .white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)

                Text(product.displayPrice)
                    .font(.headline.bold())
                    .foregroundStyle(
                        isCurrent ? .green :
                        isLowerTier ? .gray :
                        isSelected ? .orange : .white
                    )

                Text(planSubtitle(for: product))
                    .font(.system(size: 10))
                    .foregroundStyle(isCurrent ? .green : .gray)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
                    .frame(height: 26)

                Image(systemName: isCurrent ? "checkmark.circle.fill" : (isSelected ? "checkmark.circle.fill" : "circle"))
                    .font(.caption)
                    .foregroundStyle(
                        isCurrent ? .green :
                        isSelected ? .orange : .gray.opacity(0.4)
                    )
            }
            .padding(.vertical, 12)
            .padding(.horizontal, 4)
            .frame(width: cardWidth, height: 170)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(isSelected ? 0.12 : 0.08))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(
                        isCurrent ? Color.green.opacity(0.8) :
                        (isSelected && !isLowerTier) ? Color.clear :
                        Color.white.opacity(0.2),
                        lineWidth: 1.5
                    )
            )
            .modifier(ShimmerBorderModifier(
                isActive: isSelected && !isCurrent && !isLowerTier,
                reduceMotion: reduceMotion
            ))
        }
        .buttonStyle(PaywallCardButtonStyle())
        .scaleEffect(isSelected && !isCurrent && !isLowerTier ? 1.05 : 1.0)
        .offset(y: isSelected && !isCurrent && !isLowerTier ? -4 : 0)
        .animation(.spring(duration: 0.35, bounce: 0.3), value: isSelected)
        .opacity(isLowerTier ? 0.4 : 1)
        .disabled(isCurrent || isLowerTier)
    }

    private struct PlanBadgeInfo {
        let text: String
        let fill: AnyShapeStyle
    }

    private func planBadge(for product: Product, isCurrent: Bool, canUpgrade: Bool, isRecommended: Bool) -> PlanBadgeInfo? {
        if isCurrent {
            return PlanBadgeInfo(text: L10n.proCurrentPlan, fill: AnyShapeStyle(.green))
        }
        if canUpgrade {
            return PlanBadgeInfo(text: L10n.proUpgradeable, fill: AnyShapeStyle(Self.accentGradient))
        }
        if product.id == StoreManager.proLifetimeID && !storeManager.isPro {
            return PlanBadgeInfo(text: L10n.proLifetimeUnlockAll, fill: AnyShapeStyle(Self.accentGradient))
        }
        if isRecommended && !storeManager.isPro {
            return PlanBadgeInfo(text: L10n.proBestValue, fill: AnyShapeStyle(Self.accentGradient))
        }
        return nil
    }

    // MARK: - CTA Bar

    private var ctaBar: some View {
        VStack(spacing: 8) {
            if storeManager.isLifetime {
                ctaButton(title: L10n.close, gradient: LinearGradient(colors: [.green], startPoint: .leading, endPoint: .trailing)) {
                    dismiss()
                }
                .disabled(false)
                .opacity(1)
            } else {
                ctaButton(title: primaryCTA, gradient: Self.accentGradient, showSpinner: isPurchasing) {
                    await purchaseSelected()
                }
                .disabled(isPurchasing || selectedProduct == nil || selectedProduct?.id == currentProductID)
                .opacity((isPurchasing || selectedProduct == nil || selectedProduct?.id == currentProductID) ? 0.6 : 1)
            }

            Text(L10n.proLegalFooter)
                .font(.caption2)
                .foregroundStyle(.gray.opacity(0.6))
                .multilineTextAlignment(.center)

            HStack(spacing: 4) {
                Link(L10n.proTermsOfService, destination: URL(string: "https://www.notion.so/Terms-of-Service-307a84c6e28d80f28d0cfbdbf103b5e5?source=copy_link")!)
                Text(L10n.separatorDot)
                    .foregroundStyle(.gray.opacity(0.4))
                Link(L10n.proPrivacyPolicy, destination: URL(string: "https://www.notion.so/Privacy-Policy-307a84c6e28d80ac85edfc302e2e3b41?source=copy_link")!)
                Text(L10n.separatorDot)
                    .foregroundStyle(.gray.opacity(0.4))
                Button(L10n.proRestorePurchases) {
                    Task { await restorePurchases() }
                }
            }
            .font(.caption)
            .foregroundStyle(.white.opacity(0.7))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 10)
        .background(
            LinearGradient(
                colors: [.clear, .black.opacity(0.95), .black],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea(edges: .bottom)
        )
    }

    private func ctaButton(title: String, gradient: LinearGradient, showSpinner: Bool = false, action: @escaping () async -> Void) -> some View {
        Button {
            Task { await action() }
        } label: {
            HStack(spacing: 8) {
                if showSpinner {
                    ProgressView()
                        .tint(.white)
                }
                Text(title)
                    .font(.headline.bold())
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(.white)
            .frame(height: 52)
            .frame(maxWidth: .infinity)
            .background(gradient, in: Capsule())
            .shadow(color: .orange.opacity(0.3), radius: 8, y: 4)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Helpers

    private var primaryCTA: String {
        if isPurchasing { return L10n.loading }
        guard let selectedProduct else { return L10n.loading }

        if storeManager.isPro && !storeManager.isLifetime {
            let action = selectedProduct.id == StoreManager.proLifetimeID
                ? L10n.proPurchaseLifetime
                : L10n.proUpgradeNow
            return "\(action) \(L10n.separatorDot) \(selectedProduct.displayPrice)"
        }

        let action = selectedProduct.id == StoreManager.proLifetimeID
            ? L10n.proPurchaseLifetime
            : L10n.proSubscribeNow

        if selectedProduct.id != StoreManager.proLifetimeID,
           storeManager.isEligibleForIntroOffer(selectedProduct.id),
           let days = storeManager.introOfferDays(for: selectedProduct) {
            return L10n.proStartFreeTrial(days)
        }

        return "\(action) \(L10n.separatorDot) \(selectedProduct.displayPrice)"
    }

    private var splashCaption: String {
        guard let currentPlanDisplayName else { return L10n.proSubheadline }
        return "\(L10n.proSubheadline)\n\(currentPlanDisplayName)"
    }

    private var currentPlanDisplayName: String? {
        if storeManager.isLifetime { return L10n.proLifetimeLabel }
        guard let current = storeManager.currentSubscription else { return nil }
        return localizedProductName(for: current)
    }

    private var currentProductID: String? {
        if storeManager.isLifetime { return StoreManager.proLifetimeID }
        return storeManager.currentSubscription?.id
    }

    private var orderedProducts: [Product] {
        let preferredOrder = [StoreManager.proMonthlyID, StoreManager.proYearlyID, StoreManager.proLifetimeID]
        let ordered = preferredOrder.compactMap { id in
            storeManager.products.first(where: { $0.id == id })
        }
        let remaining = storeManager.products.filter { product in
            !preferredOrder.contains(product.id)
        }
        return ordered + remaining
    }

    private func planSubtitle(for product: Product) -> String {
        if product.id == currentProductID { return L10n.proCurrentPlan }
        if storeManager.isPro && isUpgrade(product) {
            if product.id == StoreManager.proLifetimeID {
                return L10n.proLifetimeLabel
            }
            if product.id == StoreManager.proYearlyID {
                let savings = storeManager.yearlySavingsPercent
                if savings > 0 { return L10n.proSaveBadge(savings) }
            }
            return L10n.proUpgradeable
        }
        if product.id == StoreManager.proYearlyID {
            let savings = storeManager.yearlySavingsPercent
            if savings > 0 {
                if !storeManager.isPro,
                   storeManager.isEligibleForIntroOffer(product.id),
                   let days = storeManager.introOfferDays(for: product) {
                    return "\(L10n.proTrialBadge(days)) · \(L10n.proSaveBadge(savings))"
                }
                return L10n.proSaveBadge(savings)
            }
        }
        if product.id == StoreManager.proLifetimeID {
            return L10n.proLifetimePlanHint
        }
        if product.id == StoreManager.proMonthlyID {
            if !storeManager.isPro,
               storeManager.isEligibleForIntroOffer(product.id),
               let days = storeManager.introOfferDays(for: product) {
                return "\(L10n.proTrialBadge(days)) · \(L10n.proMonthlyPlanHint)"
            }
            return L10n.proMonthlyPlanHint
        }
        if product.id == StoreManager.proYearlyID {
            if !storeManager.isPro,
               storeManager.isEligibleForIntroOffer(product.id),
               let days = storeManager.introOfferDays(for: product) {
                return "\(L10n.proTrialBadge(days)) · \(L10n.proYearlyPlanHint)"
            }
            return L10n.proYearlyPlanHint
        }
        return L10n.proPlanDescriptionFallback
    }

    // MARK: - Actions

    private func purchaseSelected() async {
        if selectedProduct == nil {
            await storeManager.loadProducts()
            ensureSelectedProduct()
        }

        guard let product = selectedProduct else {
            errorText = storeManager.errorMessage ?? L10n.proProductsLoadFailed
            showError = true
            return
        }

        isPurchasing = true
        defer { isPurchasing = false }

        do {
            let success = try await storeManager.purchase(product)
            if success {
                dismiss()
            } else if let message = storeManager.errorMessage, !message.isEmpty {
                errorText = message
                showError = true
            }
        } catch {
            errorText = error.localizedDescription
            showError = true
            HapticFeedback.error()
        }
    }

    private func restorePurchases() async {
        await storeManager.restore()
        if storeManager.isPro {
            HapticFeedback.success()
            dismiss()
        }
    }

    private func ensureSelectedProduct() {
        if let current = selectedProduct,
           storeManager.products.contains(where: { $0.id == current.id }) {
            if storeManager.isPro && !storeManager.isLifetime {
                if !isUpgrade(current) {
                    selectedProduct = firstUpgradeProduct
                }
            }
            return
        }

        if storeManager.isPro && !storeManager.isLifetime {
            selectedProduct = firstUpgradeProduct
            return
        }

        selectedProduct = storeManager.yearlyProduct
            ?? storeManager.monthlyProduct
            ?? storeManager.lifetimeProduct
            ?? storeManager.products.first
    }

    private var firstUpgradeProduct: Product? {
        orderedProducts.first { isUpgrade($0) }
    }

    private func localizedProductName(for product: Product) -> String {
        switch product.id {
        case StoreManager.proMonthlyID:
            return L10n.proMonthlyPlanName
        case StoreManager.proYearlyID:
            return L10n.proYearlyPlanName
        case StoreManager.proLifetimeID:
            return L10n.proLifetimePlanName
        default:
            return product.displayName
        }
    }

    // MARK: - Plan Tier

    private static let tierOrder: [String: Int] = [
        StoreManager.proMonthlyID: 0,
        StoreManager.proYearlyID: 1,
        StoreManager.proLifetimeID: 2,
    ]

    private var currentTier: Int {
        guard let id = currentProductID else { return -1 }
        return Self.tierOrder[id] ?? -1
    }

    private func tier(for product: Product) -> Int {
        Self.tierOrder[product.id] ?? -1
    }

    private func isUpgrade(_ product: Product) -> Bool {
        tier(for: product) > currentTier
    }

    // MARK: - Animation

    private var appearanceAnimation: Animation {
        reduceMotion ? .linear(duration: 0.01) : .spring(duration: 0.6, bounce: 0.3)
    }

    private func transitionOffset(_ value: CGFloat) -> CGFloat {
        if reduceMotion { return 0 }
        return isAppearing ? 0 : value
    }
}

// MARK: - Pro Feature

private enum ProFeature: String, CaseIterable, Identifiable {
    case multiAccount, analytics, firewall, widgets, siri, urlPurge, bulkDNS, tokenDiagnostics

    var id: String { rawValue }

    var title: String {
        switch self {
        case .multiAccount:     L10n.proFeatureMultiAccount
        case .analytics:        L10n.proFeatureAnalytics
        case .firewall:         L10n.proFeatureFirewall
        case .widgets:          L10n.proFeatureWidgets
        case .siri:             L10n.proFeatureSiri
        case .urlPurge:         L10n.proFeatureURLPurge
        case .bulkDNS:          L10n.proFeatureBulkDNS
        case .tokenDiagnostics: L10n.proFeatureTokenDiagnostics
        }
    }

    var icon: String {
        switch self {
        case .multiAccount:     "person.2.fill"
        case .analytics:        "chart.bar.fill"
        case .firewall:         "shield.lefthalf.filled"
        case .widgets:          "square.grid.2x2.fill"
        case .siri:             "mic.fill"
        case .urlPurge:         "link.badge.plus"
        case .bulkDNS:          "arrow.up.arrow.down.circle.fill"
        case .tokenDiagnostics: "checkmark.shield"
        }
    }

    var color: Color {
        switch self {
        case .multiAccount:     .indigo
        case .analytics:        .blue
        case .firewall:         .red
        case .widgets:          .purple
        case .siri:             .cyan
        case .urlPurge:         .orange
        case .bulkDNS:          .green
        case .tokenDiagnostics: .mint
        }
    }
}

// MARK: - Button Style

private struct PaywallCardButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? 0.7 : 1.0)
            .scaleEffect(reduceMotion ? 1.0 : (configuration.isPressed ? 0.98 : 1.0))
            .animation(reduceMotion ? .none : .easeInOut(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview {
    PaywallView()
        .environment(StoreManager())
}
