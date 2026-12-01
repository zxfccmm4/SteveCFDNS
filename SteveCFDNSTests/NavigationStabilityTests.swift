import Foundation
import ObjectiveC.runtime
import OSLog
import SwiftUI
import UIKit
import XCTest
@testable import SteveCFDNS

@MainActor
final class NavigationStabilityTests: XCTestCase {

    override func tearDown() {
        NavigationStabilityURLProtocol.requestHandler = nil
        RevealablePaddingProbe.uninstall()
        super.tearDown()
    }

    func testZoneAnalyticsPointUsesStableTimestampIdentity() {
        let timestamp = Date(timeIntervalSince1970: 1_763_000_000)
        let first = ZoneAnalyticsPoint(
            timestamp: timestamp,
            requests: 1200,
            pageViews: 600,
            visitors: 180,
            bandwidth: 4_096_000
        )
        let second = ZoneAnalyticsPoint(
            timestamp: timestamp,
            requests: 1250,
            pageViews: 620,
            visitors: 190,
            bandwidth: 4_196_000
        )

        XCTAssertEqual(
            first.id,
            second.id,
            "ZoneAnalyticsPoint must use deterministic timestamp identity to avoid Chart mark churn"
        )
    }

    func testZoneDetailToAnalyticsNavigationUsesInlineTitlesAndZeroScrollBarCoupling() async throws {
        RevealablePaddingProbe.install()
        let startDate = Date()
        let client = makeMockClient(pointCount: 8)
        await client.setToken("test-analytics-nav-token")

        let authManager = AuthManager(keychain: KeychainService())
        defer { authManager.logout() }
        try authManager.addAccount(token: "test-analytics-nav-token", label: "TestAccount")

        CacheManager.shared.saveDomainLifecycle(
            domain: "example.com",
            registeredAt: Date(timeIntervalSince1970: 1_700_000_000),
            expiresAt: Date(timeIntervalSince1970: 1_900_000_000)
        )

        let window = mountInSceneWindow(
            MainTabView()
                .environment(authManager)
                .environment(\.apiClient, client)
        )
        defer {
            window.rootViewController = UIViewController()
            window.layoutIfNeeded()
        }

        // 1. Navigate from ZoneListView -> ZoneDetailView
        var reachedDetail = false
        for _ in 0..<140 {
            CFRunLoopRunInMode(.defaultMode, 0.016, false)
            window.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(10))
            if let nav = findNavController(in: window.rootViewController), nav.viewControllers.count >= 2 {
                reachedDetail = true
                break
            }
            if let cv = topVisibleCollectionView(in: window),
               cv.numberOfSections > 0,
               let targetSec = (0..<cv.numberOfSections).last(where: { cv.numberOfItems(inSection: $0) == 1 }) {
                triggerCellSelection(collectionView: cv, indexPath: IndexPath(item: 0, section: targetSec))
            }
        }
        XCTAssertTrue(reachedDetail, "Expected ZoneListView to push ZoneDetailView")

        // 2. Wait for ZoneDetailView Form to mount and zoom transition to finish
        let nav = try XCTUnwrap(findNavController(in: window.rootViewController))
        var detailCV: UICollectionView?
        for _ in 0..<180 {
            CFRunLoopRunInMode(.defaultMode, 0.016, false)
            window.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(10))
            if let topView = nav.topViewController?.view,
               let cv = findViews(ofType: UICollectionView.self, in: topView).first(where: {
                   $0.numberOfSections >= 6 && $0.numberOfItems(inSection: 1) >= 5
               }),
               nav.transitionCoordinator == nil {
                detailCV = cv
                break
            }
        }
        XCTAssertNotNil(detailCV, "Expected ZoneDetailView Form to mount")
        XCTAssertEqual(nav.viewControllers.count, 2)
        XCTAssertEqual(
            nav.topViewController?.navigationItem.largeTitleDisplayMode,
            .never,
            "Pushed ZoneDetailView must use .inline (.never large title) mode"
        )
        if #available(iOS 18.0, *) {
            XCTAssertNotNil(
                nav.viewControllers[1].preferredTransition,
                "ZoneDetailView pushed from ZoneRowView card must use iOS 18+ zoom transition"
            )
        }

        // 3. Tap Traffic Analytics ("流量统计" at section 1, item 4) and verify transition has zero revealable top-bar padding coupling
        RevealablePaddingProbe.reset()
        if let cv = detailCV {
            let analyticsIP = IndexPath(item: 4, section: 1)
            if cv.cellForItem(at: analyticsIP) == nil {
                cv.scrollToItem(at: analyticsIP, at: .centeredVertically, animated: false)
                cv.layoutIfNeeded()
            }
            triggerCellSelection(collectionView: cv, indexPath: analyticsIP)
        }

        for _ in 0..<120 {
            CFRunLoopRunInMode(.defaultMode, 0.016, false)
            window.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(10))
            if nav.viewControllers.count >= 3 && nav.transitionCoordinator == nil {
                break
            }
        }

        XCTAssertEqual(nav.viewControllers.count, 3, "Expected AnalyticsView to be pushed onto NavigationStack")
        XCTAssertEqual(
            nav.topViewController?.navigationItem.largeTitleDisplayMode,
            .never,
            "Pushed AnalyticsView must use .inline (.never large title) display mode"
        )
        if #available(iOS 18.0, *), nav.viewControllers.count >= 3 {
            XCTAssertNotNil(
                nav.viewControllers[2].preferredTransition,
                "AnalyticsView pushed from ZoneDetailView must use iOS 18+ zoom transition"
            )
        }
        XCTAssertEqual(
            RevealablePaddingProbe.calls,
            0,
            "Pushing AnalyticsView must not invoke _revealableContentPaddingForObservedScrollView (iOS 27 0x8BADF00D transition loop)"
        )

        // 4. Scroll AnalyticsView and switch 1d/30d/7d ranges (including 1-point and 0-point payloads)
        RevealablePaddingProbe.reset()
        if let analyticsSV = findVisibleScrollViews(in: window).max(by: { $0.contentSize.height < $1.contentSize.height }) {
            driveScrollSweep(scrollView: analyticsSV, window: window)
        }
        XCTAssertEqual(
            RevealablePaddingProbe.calls,
            0,
            "Scrolling AnalyticsView must not invoke _revealableContentPaddingForObservedScrollView"
        )

        if let seg = findView(ofType: UISegmentedControl.self, in: window) {
            configureMockPointCount(1)
            seg.selectedSegmentIndex = 0
            seg.sendActions(for: .valueChanged)
            for _ in 0..<20 {
                CFRunLoopRunInMode(.defaultMode, 0.016, false)
                try await Task.sleep(for: .milliseconds(8))
            }

            configureMockPointCount(0)
            seg.selectedSegmentIndex = 2
            seg.sendActions(for: .valueChanged)
            for _ in 0..<20 {
                CFRunLoopRunInMode(.defaultMode, 0.016, false)
                try await Task.sleep(for: .milliseconds(8))
            }
        }

        let glassWarnings = collectGlassWarnings(since: startDate)
        XCTAssertEqual(glassWarnings, [])
    }

    func testRuleEditScrollEmitsZeroGlassMultipleUpdateWarnings() async throws {
        let startDate = Date()
        let client = makeMockClient(pointCount: 8)
        await client.setToken("test-analytics-nav-token")

        let sampleRule = RulesetRule(
            id: "rule-edit-1",
            action: "route",
            expression: "(http.host eq \"a.example.com\") and (http.request.uri.path contains \"/api\") and (ip.geoip.country eq \"US\") and (http.request.method eq \"POST\")",
            description: "Complex Origin Rule",
            enabled: true,
            actionParameters: nil,
            ratelimit: nil,
            position: nil,
            lastUpdated: Date()
        )

        let window = mountInSceneWindow(
            TabView {
                Tab("Zones", systemImage: "globe") {
                    NavigationStack {
                        RuleEditView(
                            title: "Edit Origin Rule",
                            phase: RulesetPhase.origin.rawValue,
                            initialRule: sampleRule,
                            apiClient: client,
                            zoneId: "zone-diag-1",
                            onCreate: nil,
                            onUpdate: { _ in },
                            onCancel: {}
                        )
                    }
                    .adaptiveToolbarMinimization()
                }
            }
        )
        defer {
            window.rootViewController = UIViewController()
            window.layoutIfNeeded()
        }

        for _ in 0..<30 {
            CFRunLoopRunInMode(.defaultMode, 0.016, false)
            window.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(10))
        }

        if let sv = findVisibleScrollViews(in: window).max(by: { $0.contentSize.height < $1.contentSize.height }) {
            driveScrollSweep(scrollView: sv, window: window)
        }

        let glassWarnings = collectGlassWarnings(since: startDate)
        XCTAssertEqual(
            glassWarnings,
            [],
            "Scrolling RuleEditView condition cards must not trigger 'glassEffect() tried to update multiple times per frame.'"
        )
    }

    func testZoomTransitionAppliesToEditCardSheetButNotAddSheet() async throws {
        guard #available(iOS 18.0, *) else { return }

        @MainActor
        final class TriggerBox {
            var openEdit: (() -> Void)?
            var openAdd: (() -> Void)?
            var closeAll: (() -> Void)?
        }

        structControllableSheetHarness: do {
            let box = TriggerBox()
            struct ControlledHarness: View {
                let box: TriggerBox
                @Namespace private var zoomNamespace
                @State private var mode: String?

                var body: some View {
                    NavigationStack {
                        List {
                            Text("DNS Card")
                                .adaptiveMatchedTransitionSource(id: "record-123", in: zoomNamespace)
                        }
                        .onAppear {
                            box.openEdit = { mode = "edit" }
                            box.openAdd = { mode = "add" }
                            box.closeAll = { mode = nil }
                        }
                        .sheet(
                            isPresented: Binding(
                                get: { mode != nil },
                                set: { if !$0 { mode = nil } }
                            )
                        ) {
                            NavigationStack {
                                Text(mode ?? "")
                            }
                            .adaptiveZoomNavigationTransition(
                                sourceID: mode == "edit" ? "record-123" : nil,
                                in: zoomNamespace
                            )
                        }
                    }
                }
            }

            let window = mountInSceneWindow(ControlledHarness(box: box))
            defer {
                window.rootViewController = UIViewController()
                window.layoutIfNeeded()
            }

            for _ in 0..<20 {
                CFRunLoopRunInMode(.defaultMode, 0.016, false)
                window.layoutIfNeeded()
            }

            box.openEdit?()
            for _ in 0..<40 {
                CFRunLoopRunInMode(.defaultMode, 0.016, false)
                window.layoutIfNeeded()
                try await Task.sleep(for: .milliseconds(10))
                if window.rootViewController?.presentedViewController != nil { break }
            }
            let editPresentedVC = try XCTUnwrap(window.rootViewController?.presentedViewController)
            XCTAssertNotNil(
                editPresentedVC.preferredTransition,
                "Card edit sheet must configure UIViewController.preferredTransition (.zoom)"
            )

            box.closeAll?()
            for _ in 0..<50 {
                CFRunLoopRunInMode(.defaultMode, 0.016, false)
                window.layoutIfNeeded()
                try await Task.sleep(for: .milliseconds(10))
                if window.rootViewController?.presentedViewController == nil { break }
            }

            box.openAdd?()
            for _ in 0..<40 {
                CFRunLoopRunInMode(.defaultMode, 0.016, false)
                window.layoutIfNeeded()
                try await Task.sleep(for: .milliseconds(10))
                if window.rootViewController?.presentedViewController != nil { break }
            }
            let addPresentedVC = try XCTUnwrap(window.rootViewController?.presentedViewController)
            XCTAssertNil(
                addPresentedVC.preferredTransition,
                "Toolbar '+' add sheet (sourceID == nil) must fall back to default sheet transition"
            )
        }
    }

    func testAboutCapabilityNavigationFromSettingsPushesDetailView() async throws {
        let startDate = Date()
        let client = makeMockClient(pointCount: 2)
        await client.setToken("test-about-nav-token")

        let authManager = AuthManager(keychain: KeychainService())

        let window = mountInSceneWindow(
            NavigationStack {
                SettingsView()
            }
            .environment(authManager)
            .environment(\.apiClient, client)
        )
        defer {
            window.rootViewController = UIViewController()
            window.layoutIfNeeded()
        }

        // 1. Navigate from SettingsView -> AboutView (second-to-last section in DEBUG, last in Release)
        let nav = try XCTUnwrap(findNavController(in: window.rootViewController))
        var reachedAbout = false
        var tappedAbout = false
        for _ in 0..<120 {
            CFRunLoopRunInMode(.defaultMode, 0.016, false)
            window.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(10))
            if nav.viewControllers.count >= 2 && nav.transitionCoordinator == nil {
                reachedAbout = true
                break
            }
            if !tappedAbout,
               nav.viewControllers.count == 1,
               let cv = topVisibleCollectionView(in: window),
               cv.numberOfSections >= 4 {
                #if DEBUG
                let aboutSection = cv.numberOfSections - 2
                #else
                let aboutSection = cv.numberOfSections - 1
                #endif
                if cv.numberOfItems(inSection: aboutSection) > 0 {
                    tappedAbout = true
                    triggerCellSelection(collectionView: cv, indexPath: IndexPath(item: 0, section: aboutSection))
                }
            }
        }
        XCTAssertTrue(reachedAbout, "Expected SettingsView to push AboutView")
        XCTAssertEqual(nav.viewControllers.count, 2)
        XCTAssertEqual(nav.topViewController?.navigationItem.title, L10n.About.title)
        if #available(iOS 18.0, *) {
            XCTAssertNil(
                nav.viewControllers[1].preferredTransition,
                "Plain Settings row (AboutView) must keep default push transition"
            )
        }

        // 2. Tap the first capability row under "应用说明" (section 1, item 0) in AboutView
        let firstCapability = try XCTUnwrap(AboutCapability.all.first)
        var reachedDetail = false
        var tappedCapability = false
        for _ in 0..<120 {
            CFRunLoopRunInMode(.defaultMode, 0.016, false)
            window.layoutIfNeeded()
            try await Task.sleep(for: .milliseconds(10))
            if nav.viewControllers.count >= 3 && nav.transitionCoordinator == nil {
                reachedDetail = true
                break
            }
            if !tappedCapability,
               nav.viewControllers.count == 2,
               let topView = nav.topViewController?.view,
               let cv = findViews(ofType: UICollectionView.self, in: topView).first(where: {
                   $0.numberOfSections >= 2 && $0.numberOfItems(inSection: 1) == AboutCapability.all.count
               }) {
                tappedCapability = true
                triggerCellSelection(collectionView: cv, indexPath: IndexPath(item: 0, section: 1))
            }
        }

        let navWarnings = collectNavigationWarnings(since: startDate)
        let titles = nav.viewControllers.map { $0.navigationItem.title ?? "<nil>" }
        XCTAssertTrue(tappedCapability, "Expected AboutView capabilities section to mount; stack titles=\(titles)")
        XCTAssertEqual(
            navWarnings,
            [],
            "Navigating from SettingsView -> AboutView -> AboutCapabilityDetailView emitted SwiftUI warnings: \(navWarnings); stack titles=\(titles)"
        )
        XCTAssertTrue(reachedDetail, "Expected tapping capability row in AboutView to push AboutCapabilityDetailView; stack titles=\(titles)")
        XCTAssertEqual(
            titles,
            [L10n.settingsTitle, L10n.About.title, firstCapability.title],
            "Navigation stack order must be Settings -> About -> Capability Detail"
        )
    }

    func testSettingsHeroAndRulesOverviewZoomTransitions() async throws {
        guard #available(iOS 18.0, *) else { return }
        let client = makeMockClient(pointCount: 2)
        await client.setToken("test-zoom-nav-token")
        let authManager = AuthManager(keychain: KeychainService())

        // 1. SettingsView account hero card -> AccountListView uses iOS 18+ zoom transition
        do {
            let window = mountInSceneWindow(
                NavigationStack {
                    SettingsView()
                }
                .environment(authManager)
                .environment(\.apiClient, client)
            )
            defer {
                window.rootViewController = UIViewController()
                window.layoutIfNeeded()
            }

            let nav = try XCTUnwrap(findNavController(in: window.rootViewController))
            var tappedHero = false
            var reachedAccounts = false
            for _ in 0..<120 {
                CFRunLoopRunInMode(.defaultMode, 0.016, false)
                window.layoutIfNeeded()
                try await Task.sleep(for: .milliseconds(10))
                if nav.viewControllers.count >= 2 && nav.transitionCoordinator == nil {
                    reachedAccounts = true
                    break
                }
                if !tappedHero,
                   nav.viewControllers.count == 1,
                   let cv = topVisibleCollectionView(in: window),
                   cv.numberOfSections >= 1,
                   cv.numberOfItems(inSection: 0) > 0 {
                    tappedHero = true
                    triggerCellSelection(collectionView: cv, indexPath: IndexPath(item: 0, section: 0))
                }
            }
            XCTAssertTrue(reachedAccounts, "Expected SettingsView hero card to push AccountListView")
            XCTAssertEqual(nav.topViewController?.navigationItem.title, L10n.settingsAccountManagement)
            XCTAssertNotNil(
                nav.viewControllers[1].preferredTransition,
                "AccountListView pushed from SettingsProfileRow hero card must use iOS 18+ zoom transition"
            )
        }

        // 2. RulesOverviewView -> PhaseRulesListView & PageRuleListView both use iOS 18+ zoom transition
        do {
            let window = mountInSceneWindow(
                NavigationStack {
                    RulesOverviewView(zoneId: "zone-diag-1", apiClient: client)
                }
                .environment(\.apiClient, client)
            )
            defer {
                window.rootViewController = UIViewController()
                window.layoutIfNeeded()
            }

            let nav = try XCTUnwrap(findNavController(in: window.rootViewController))
            var tappedPhase = false
            var reachedPhase = false
            for _ in 0..<120 {
                CFRunLoopRunInMode(.defaultMode, 0.016, false)
                window.layoutIfNeeded()
                try await Task.sleep(for: .milliseconds(10))
                if nav.viewControllers.count >= 2 && nav.transitionCoordinator == nil {
                    reachedPhase = true
                    break
                }
                if !tappedPhase,
                   nav.viewControllers.count == 1,
                   let cv = topVisibleCollectionView(in: window),
                   cv.numberOfSections >= 2,
                   cv.numberOfItems(inSection: 0) > 0 {
                    tappedPhase = true
                    triggerCellSelection(collectionView: cv, indexPath: IndexPath(item: 0, section: 0))
                }
            }
            XCTAssertTrue(reachedPhase, "Expected RulesOverviewView to push PhaseRulesListView")
            XCTAssertNotNil(
                nav.viewControllers[1].preferredTransition,
                "PhaseRulesListView pushed from RulesOverviewView must use iOS 18+ zoom transition"
            )

            nav.popViewController(animated: false)
            for _ in 0..<30 {
                CFRunLoopRunInMode(.defaultMode, 0.016, false)
                window.layoutIfNeeded()
                try await Task.sleep(for: .milliseconds(10))
                if nav.viewControllers.count == 1 && nav.transitionCoordinator == nil { break }
            }

            var tappedLegacy = false
            var reachedPageRules = false
            for _ in 0..<120 {
                CFRunLoopRunInMode(.defaultMode, 0.016, false)
                window.layoutIfNeeded()
                try await Task.sleep(for: .milliseconds(10))
                if nav.viewControllers.count >= 2 && nav.transitionCoordinator == nil {
                    reachedPageRules = true
                    break
                }
                if !tappedLegacy,
                   nav.viewControllers.count == 1,
                   let cv = topVisibleCollectionView(in: window),
                   cv.numberOfSections >= 2 {
                    let legacySection = cv.numberOfSections - 1
                    let legacyIP = IndexPath(item: 0, section: legacySection)
                    if cv.numberOfItems(inSection: legacySection) > 0 {
                        if cv.cellForItem(at: legacyIP) == nil {
                            cv.scrollToItem(at: legacyIP, at: .centeredVertically, animated: false)
                            cv.layoutIfNeeded()
                        }
                        tappedLegacy = true
                        triggerCellSelection(collectionView: cv, indexPath: legacyIP)
                    }
                }
            }
            XCTAssertTrue(reachedPageRules, "Expected RulesOverviewView legacy row to push PageRuleListView")
            XCTAssertEqual(nav.topViewController?.navigationItem.title, L10n.pageRulesTitle)
            XCTAssertNotNil(
                nav.viewControllers[1].preferredTransition,
                "PageRuleListView pushed from RulesOverviewView must use iOS 18+ zoom transition"
            )
        }
    }

    // MARK: - Helpers

    private func driveScrollSweep(scrollView: UIScrollView, window: UIWindow) {
        let perfSel = NSSelectorFromString("_performScrollTest:iterations:delta:length:scrollAxis:")
        if scrollView.responds(to: perfSel) {
            typealias PerformScrollFn = @convention(c) (AnyObject, Selector, NSString, Int, Int, Int, Int) -> Void
            let imp = scrollView.method(for: perfSel)
            let fn = unsafeBitCast(imp, to: PerformScrollFn.self)
            fn(scrollView, perfSel, "scrollCheck" as NSString, 2, 18, 500, 2)
            for _ in 0..<45 {
                CFRunLoopRunInMode(.defaultMode, 0.016, false)
                window.layoutIfNeeded()
            }
        }
        let notifySel = NSSelectorFromString("_notifyDidScroll")
        let maxOffset = max(300, scrollView.contentSize.height - scrollView.bounds.height + 120)
        for step in 0...50 {
            let wave = (1.0 - cos((Double(step) / 50.0) * .pi * 4.0)) * 0.5
            scrollView.setContentOffset(CGPoint(x: 0, y: CGFloat(wave) * maxOffset), animated: false)
            if scrollView.responds(to: notifySel) {
                _ = scrollView.perform(notifySel)
            }
            scrollView.layoutIfNeeded()
            window.layoutIfNeeded()
            CFRunLoopRunInMode(.defaultMode, 0.008, false)
        }
    }

    private func triggerCellSelection(collectionView cv: UICollectionView, indexPath: IndexPath) {
        _ = cv.delegate?.collectionView?(cv, shouldHighlightItemAt: indexPath)
        cv.delegate?.collectionView?(cv, didHighlightItemAt: indexPath)
        _ = cv.delegate?.collectionView?(cv, shouldSelectItemAt: indexPath)
        cv.selectItem(at: indexPath, animated: false, scrollPosition: [])
        cv.delegate?.collectionView?(cv, didSelectItemAt: indexPath)
        cv.delegate?.collectionView?(cv, didUnhighlightItemAt: indexPath)
    }

    private func topVisibleCollectionView(in root: UIView) -> UICollectionView? {
        findViews(ofType: UICollectionView.self, in: root)
            .filter { !$0.isHidden && $0.alpha > 0.01 && $0.window != nil && $0.bounds.height > 150 && $0.bounds.width > 150 }
            .last
    }

    private func findNavController(in vc: UIViewController?) -> UINavigationController? {
        guard let vc else { return nil }
        if let nav = vc as? UINavigationController { return nav }
        for child in vc.children {
            if let found = findNavController(in: child) { return found }
        }
        return nil
    }

    private func findView<T: UIView>(ofType type: T.Type, in view: UIView) -> T? {
        if let matched = view as? T, !matched.isHidden, matched.alpha > 0.01 { return matched }
        for sub in view.subviews {
            if let found = findView(ofType: type, in: sub) { return found }
        }
        return nil
    }

    private func findViews<T: UIView>(ofType type: T.Type, in view: UIView) -> [T] {
        var out: [T] = []
        if let matched = view as? T { out.append(matched) }
        for sub in view.subviews {
            out.append(contentsOf: findViews(ofType: type, in: sub))
        }
        return out
    }

    private func findVisibleScrollViews(in view: UIView) -> [UIScrollView] {
        var result: [UIScrollView] = []
        if let sv = view as? UIScrollView, !sv.isHidden, sv.alpha > 0.01, sv.bounds.height > 150 {
            result.append(sv)
        }
        for sub in view.subviews {
            result.append(contentsOf: findVisibleScrollViews(in: sub))
        }
        return result
    }

    private func mountInSceneWindow<V: View>(_ rootView: V) -> UIWindow {
        let scene = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .first
        let window: UIWindow
        if let existing = scene?.windows.first {
            window = existing
        } else if let scene {
            window = UIWindow(windowScene: scene)
        } else {
            window = UIWindow(frame: CGRect(x: 0, y: 0, width: 393, height: 852))
        }
        window.rootViewController = UIHostingController(rootView: rootView)
        window.makeKeyAndVisible()
        window.layoutIfNeeded()
        return window
    }

    private func collectGlassWarnings(since date: Date) -> [String] {
        guard let store = try? OSLogStore(scope: .currentProcessIdentifier) else { return [] }
        let pos = store.position(date: date)
        guard let entries = try? store.getEntries(at: pos) else { return [] }
        var out: [String] = []
        for case let entry as OSLogEntryLog in entries {
            let msg = entry.composedMessage
            if msg.localizedCaseInsensitiveContains("glassEffect()")
                || msg.localizedCaseInsensitiveContains("multiple times per frame") {
                out.append(msg)
            }
        }
        return out
    }


    private func collectNavigationWarnings(since date: Date) -> [String] {
        guard let store = try? OSLogStore(scope: .currentProcessIdentifier) else { return [] }
        let pos = store.position(date: date)
        guard let entries = try? store.getEntries(at: pos) else { return [] }
        var out: [String] = []
        for case let entry as OSLogEntryLog in entries {
            let msg = entry.composedMessage
            if msg.localizedCaseInsensitiveContains("navigationDestination")
                || msg.localizedCaseInsensitiveContains("NavigationLink")
                || msg.localizedCaseInsensitiveContains("Update NavigationAuthority") {
                out.append(msg)
            }
        }
        return out
    }

    private func makeMockClient(pointCount: Int) -> CloudflareAPIClient {
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [NavigationStabilityURLProtocol.self]
        configureMockPointCount(pointCount)
        return CloudflareAPIClient(session: URLSession(configuration: config))
    }

    private func configureMockPointCount(_ pointCount: Int) {
        let dayFormatter = DateFormatter()
        dayFormatter.calendar = Calendar(identifier: .gregorian)
        dayFormatter.locale = Locale(identifier: "en_US_POSIX")
        dayFormatter.timeZone = TimeZone(secondsFromGMT: 0)
        dayFormatter.dateFormat = "yyyy-MM-dd"
        let today = Date()

        NavigationStabilityURLProtocol.requestHandler = { request in
            let url = request.url!
            let path = url.path
            let payload: String

            if path.contains("/graphql") {
                let groups: String
                if pointCount <= 0 {
                    groups = ""
                } else {
                    groups = (0..<pointCount).map { offset -> String in
                        let date = Calendar.current.date(byAdding: .day, value: -(pointCount - 1 - offset), to: today) ?? today
                        let dateStr = dayFormatter.string(from: date)
                        let req = 1500 + offset * 420
                        let pv = 800 + offset * 210
                        let bytes = req * 8192
                        let uniq = 230 + offset * 35
                        return """
                        {"dimensions":{"date":"\(dateStr)"},"sum":{"requests":\(req),"pageViews":\(pv),"bytes":\(bytes)},"uniq":{"uniques":\(uniq)}}
                        """
                    }.joined(separator: ",")
                }
                payload = """
                {"data":{"viewer":{"zones":[{"httpRequests1dGroups":[\(groups)]}]}}}
                """
            } else if path.hasSuffix("/zones/zone-diag-1") {
                payload = """
                {"success":true,"errors":[],"messages":[],"result":{"id":"zone-diag-1","name":"example.com","status":"active","paused":false,"type":"full","development_mode":0,"name_servers":["ns1.cloudflare.com","ns2.cloudflare.com"],"original_name_servers":["ns1.old.com","ns2.old.com"],"modified_on":"2026-01-01T00:00:00Z","created_on":"2025-01-01T00:00:00Z","account":{"id":"acc-1","name":"Test Account"},"plan":{"id":"free","name":"Free Website"}}}
                """
            } else if path.contains("/zones") && !path.contains("/rulesets") {
                payload = """
                {"success":true,"errors":[],"messages":[],"result":[{"id":"zone-diag-1","name":"example.com","status":"active","paused":false,"type":"full","development_mode":0,"name_servers":["ns1.cloudflare.com","ns2.cloudflare.com"],"modified_on":"2026-01-01T00:00:00Z","created_on":"2025-01-01T00:00:00Z","account":{"id":"acc-1","name":"Test Account"}}],"result_info":{"page":1,"per_page":50,"count":1,"total_count":1,"total_pages":1}}
                """
            } else {
                payload = """
                {"success":true,"errors":[],"messages":[],"result":[]}
                """
            }
            let http = HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!
            return (http, Data(payload.utf8))
        }
    }
}

private enum RevealablePaddingProbe {
    nonisolated(unsafe) static var calls = 0
    nonisolated(unsafe) private static var installed = false
    nonisolated(unsafe) private static var origIMP: IMP?
    private static let sel = NSSelectorFromString("_revealableContentPaddingForObservedScrollView:includeContentWithCollapsedAffinity:")

    static func install() {
        guard !installed, let m = class_getInstanceMethod(UINavigationController.self, sel) else { return }
        installed = true
        origIMP = method_getImplementation(m)
        typealias OrigFn = @convention(c) (AnyObject, Selector, AnyObject?, Bool) -> CGFloat
        let block: @convention(block) (AnyObject, AnyObject?, Bool) -> CGFloat = { obj, sv, flag in
            calls += 1
            let fn = unsafeBitCast(origIMP!, to: OrigFn.self)
            return fn(obj, sel, sv, flag)
        }
        method_setImplementation(m, imp_implementationWithBlock(block))
    }

    static func uninstall() {
        guard installed, let m = class_getInstanceMethod(UINavigationController.self, sel), let imp = origIMP else { return }
        method_setImplementation(m, imp)
        installed = false
    }

    static func reset() {
        calls = 0
    }
}

private final class NavigationStabilityURLProtocol: URLProtocol {
    nonisolated(unsafe) static var requestHandler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = Self.requestHandler else {
            client?.urlProtocol(self, didFailWithError: URLError(.badServerResponse))
            return
        }
        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            guard let self else { return }
            do {
                let (response, data) = try handler(self.request)
                self.client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
                self.client?.urlProtocol(self, didLoad: data)
                self.client?.urlProtocolDidFinishLoading(self)
            } catch {
                self.client?.urlProtocol(self, didFailWithError: error)
            }
        }
    }

    override func stopLoading() {}
}
