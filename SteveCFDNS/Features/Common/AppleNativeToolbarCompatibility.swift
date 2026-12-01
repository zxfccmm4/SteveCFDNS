import SwiftUI

extension View {
    /// Intentional no-op: `toolbarMinimizationBehavior(.onScrollDown, for: .navigationBar)`
    /// triggers a synchronous `setSafeAreaInsets:` / `_observeScrollViewDidScroll:` layout
    /// loop (`0x8BADF00D` watchdog) inside `_UINavigationParallaxTransition` on iOS 27.
    @ViewBuilder
    func adaptiveToolbarMinimization() -> some View {
        self
    }

    /// Places secondary actions in the toolbar overflow on iOS 27+ and in a
    /// `secondaryAction` Menu on earlier iOS versions. No-op on macOS.
    @ViewBuilder
    func adaptiveToolbarOverflowMenu<MenuContent: View>(
        @ViewBuilder content: () -> MenuContent
    ) -> some View {
        #if os(iOS)
        if #available(iOS 27, *) {
            self.toolbarOverflowMenu(content: content)
        } else {
            self.toolbar {
                ToolbarItem(placement: .secondaryAction) {
                    Menu {
                        content()
                    } label: {
                        Label(L10n.more, systemImage: "ellipsis.circle")
                    }
                    .accessibilityLabel(L10n.more)
                }
            }
        }
        #else
        self
        #endif
    }
}

extension ToolbarContent {
    /// Keeps high-frequency actions visible longer on iOS 27+. No-op elsewhere.
    @ToolbarContentBuilder
    func adaptiveHighVisibilityPriority() -> some ToolbarContent {
        #if os(iOS)
        if #available(iOS 27, *) {
            self.visibilityPriority(.high)
        } else {
            self
        }
        #else
        self
        #endif
    }
}
