import SwiftUI
#if canImport(AppKit)
import AppKit
#endif

struct AdaptiveGlassEffectContainer<Content: View>: View {
    private let spacing: CGFloat?
    private let content: Content

    init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        if #available(iOS 26, macOS 26, *) {
            GlassEffectContainer(spacing: spacing) {
                content
            }
        } else {
            content
        }
    }
}

struct AdaptiveMatchedTransitionSourceModifier<ID: Hashable>: ViewModifier {
    let id: ID
    let namespace: Namespace.ID?
    var appliesCardSurface: Bool = true
    var cornerRadius: CGFloat = 12

    @ViewBuilder
    func body(content: Content) -> some View {
        #if os(iOS)
        if #available(iOS 18.0, *), let namespace {
            if appliesCardSurface {
                content.matchedTransitionSource(id: id, in: namespace) { configuration in
                    configuration
                        .background(Color(.secondarySystemGroupedBackground))
                        .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                }
            } else {
                content.matchedTransitionSource(id: id, in: namespace)
            }
        } else {
            content
        }
        #else
        content
        #endif
    }
}

struct AdaptiveZoomNavigationTransitionModifier<ID: Hashable>: ViewModifier {
    let sourceID: ID?
    let namespace: Namespace.ID?

    @ViewBuilder
    func body(content: Content) -> some View {
        #if os(iOS)
        if #available(iOS 18.0, *), let sourceID, let namespace {
            content.navigationTransition(.zoom(sourceID: sourceID, in: namespace))
        } else {
            content
        }
        #else
        content
        #endif
    }
}

extension EnvironmentValues {
    /// Cross-OS active-window indicator safe for iOS 17 deployment targets.
    /// Populated from `\.appearsActive` on iOS 18+/macOS 15+ via `adaptiveActiveWindowTracking()`.
    @Entry var adaptiveAppearsActive: Bool = true
}

private struct AdaptiveActiveWindowTrackingModifier: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            ActiveWindowBridge(content: content)
        } else {
            content
        }
    }

    @available(iOS 18.0, macOS 15.0, *)
    private struct ActiveWindowBridge<Wrapped: View>: View {
        @Environment(\.appearsActive) private var appearsActive
        let content: Wrapped

        var body: some View {
            content.environment(\.adaptiveAppearsActive, appearsActive)
        }
    }
}

extension View {
    /// Bridges SwiftUI's `\.appearsActive` into `\.adaptiveAppearsActive` for iOS 17+ views.
    func adaptiveActiveWindowTracking() -> some View {
        modifier(AdaptiveActiveWindowTrackingModifier())
    }

    @ViewBuilder
    func platformNavigationTitleDisplayModeInline() -> some View {
        #if os(iOS)
        self.navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }

    @ViewBuilder
    func platformNavigationTitleDisplayModeLarge() -> some View {
        #if os(iOS)
        self.navigationBarTitleDisplayMode(.large)
        #else
        self
        #endif
    }

    @ViewBuilder
    func platformFullScreenCover<Content: View>(
        isPresented: Binding<Bool>,
        onDismiss: (() -> Void)? = nil,
        @ViewBuilder content: @escaping () -> Content
    ) -> some View {
        #if os(macOS)
        self.sheet(isPresented: isPresented, onDismiss: onDismiss, content: content)
        #else
        self.fullScreenCover(isPresented: isPresented, onDismiss: onDismiss, content: content)
        #endif
    }

    @ViewBuilder
    func platformInsetGroupedListStyle() -> some View {
        #if os(macOS)
        self.listStyle(.inset)
        #else
        self.listStyle(.insetGrouped)
        #endif
    }

    @ViewBuilder
    func platformTextInputAutocapitalizationNever() -> some View {
        #if os(iOS)
        self.textInputAutocapitalization(.never)
        #else
        self
        #endif
    }

    @ViewBuilder
    func platformKeyboardTypeURL() -> some View {
        #if os(iOS)
        self.keyboardType(.URL)
        #else
        self
        #endif
    }

    @ViewBuilder
    func platformKeyboardTypeNumberPad() -> some View {
        #if os(iOS)
        self.keyboardType(.numberPad)
        #else
        self
        #endif
    }

    @ViewBuilder
    func platformListEditMode(isReordering: Bool) -> some View {
        #if os(iOS)
        self.environment(\.editMode, isReordering ? .constant(.active) : .constant(.inactive))
        #else
        self
        #endif
    }

    @ViewBuilder
    func platformHiddenNavigationBarToolbarBackground() -> some View {
        #if os(iOS)
        if #available(iOS 18, *) {
            self.toolbarBackgroundVisibility(.hidden, for: .navigationBar)
        } else {
            self.toolbarBackground(.hidden, for: .navigationBar)
        }
        #else
        self
        #endif
    }

    @ViewBuilder
    func adaptiveGlassBackground<S: Shape, Fallback: ShapeStyle>(
        in shape: S,
        fallback fallbackStyle: Fallback
    ) -> some View {
        if #available(iOS 26, macOS 26, *) {
            self.glassEffect(.regular, in: shape)
        } else {
            self.background(fallbackStyle, in: shape)
        }
    }

    @ViewBuilder
    func adaptiveInteractiveGlassBackground<S: Shape, Fallback: ShapeStyle>(
        in shape: S,
        tint: Color? = nil,
        fallback fallbackStyle: Fallback
    ) -> some View {
        if #available(iOS 26, macOS 26, *) {
            if let tint {
                self.glassEffect(.regular.tint(tint).interactive(), in: shape)
            } else {
                self.glassEffect(.regular.interactive(), in: shape)
            }
        } else {
            self.background(fallbackStyle, in: shape)
        }
    }

    @ViewBuilder
    func adaptiveGlassButtonStyle() -> some View {
        if #available(iOS 26, macOS 26, *) {
            self.buttonStyle(.glass)
        } else {
            self.buttonStyle(.bordered)
        }
    }

    @ViewBuilder
    func adaptiveGlassProminentButtonStyle() -> some View {
        if #available(iOS 26, macOS 26, *) {
            self.buttonStyle(.glassProminent)
        } else {
            self.buttonStyle(.borderedProminent)
        }
    }

    @ViewBuilder
    func adaptiveProminentButtonStyle() -> some View {
        self.buttonStyle(.borderedProminent)
    }

    @ViewBuilder
    func adaptiveBorderlessButtonStyle() -> some View {
        self.buttonStyle(.borderless)
    }

    @ViewBuilder
    func adaptiveSearchToolbarMinimize() -> some View {
        #if os(iOS)
        if #available(iOS 26, *) {
            self.searchToolbarBehavior(.minimize)
        } else {
            self
        }
        #else
        self
        #endif
    }

    @ViewBuilder
    func adaptiveTabBarMinimizeOnScrollDown() -> some View {
        #if os(iOS)
        if #available(iOS 26, *) {
            self.tabBarMinimizeBehavior(.onScrollDown)
        } else {
            self
        }
        #else
        self
        #endif
    }

    @ViewBuilder
    func adaptiveNavigationSubtitle(_ subtitle: String) -> some View {
        if subtitle.isEmpty {
            self
        } else {
            #if os(iOS)
            if #available(iOS 26, *) {
                self.navigationSubtitle(subtitle)
            } else {
                self
            }
            #else
            self.navigationSubtitle(subtitle)
            #endif
        }
    }

    func adaptiveMatchedTransitionSource<ID: Hashable>(
        id: ID,
        in namespace: Namespace.ID?,
        appliesCardSurface: Bool = true,
        cornerRadius: CGFloat = 12
    ) -> some View {
        modifier(
            AdaptiveMatchedTransitionSourceModifier(
                id: id,
                namespace: namespace,
                appliesCardSurface: appliesCardSurface,
                cornerRadius: cornerRadius
            )
        )
    }

    func adaptiveZoomNavigationTransition<ID: Hashable>(
        sourceID: ID?,
        in namespace: Namespace.ID?
    ) -> some View {
        modifier(
            AdaptiveZoomNavigationTransitionModifier(
                sourceID: sourceID,
                namespace: namespace
            )
        )
    }
}

extension ToolbarItemPlacement {
    static var platformTopBarLeading: ToolbarItemPlacement {
        #if os(macOS)
        .navigation
        #else
        .topBarLeading
        #endif
    }

    static var platformTopBarTrailing: ToolbarItemPlacement {
        #if os(macOS)
        .primaryAction
        #else
        .topBarTrailing
        #endif
    }

    /// iOS 27 can pin the primary action so it survives toolbar overflow.
    static var platformPrimaryAction: ToolbarItemPlacement {
        #if os(iOS)
        if #available(iOS 27, *) {
            return .topBarPinnedTrailing
        } else {
            return .primaryAction
        }
        #else
        return .primaryAction
        #endif
    }
}

extension Color {
    static var platformSystemBackground: Color {
        #if os(iOS)
        Color(.systemBackground)
        #else
        Color(nsColor: .textBackgroundColor)
        #endif
    }

    static var platformSystemGroupedBackground: Color {
        #if os(iOS)
        Color(.systemGroupedBackground)
        #else
        Color(nsColor: .windowBackgroundColor)
        #endif
    }

    static var platformSecondarySystemGroupedBackground: Color {
        #if os(iOS)
        Color(.secondarySystemGroupedBackground)
        #else
        Color(nsColor: .controlBackgroundColor)
        #endif
    }

    static var platformSeparator: Color {
        #if os(iOS)
        Color(.separator)
        #else
        Color(nsColor: .separatorColor)
        #endif
    }
}
