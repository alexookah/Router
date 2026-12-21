import SwiftUI

/// Hosts a router's sheet and full-screen-cover presentations on a view
/// without creating a `NavigationStack`.
///
/// Used internally by `RoutingView`, and exposed via
/// `View.routerPresentations(_:)` for containers that own their navigation
/// (a `NavigationSplitView`, `TabView`, or externally driven stack).
struct RouterPresentationsModifier<Destination: Routable>: ViewModifier {
    @Bindable var router: Router<Destination>
    /// Shared with the hosting `RoutingView`; a standalone modifier owns one.
    var namespace: Namespace.ID?
    @Namespace private var ownNamespace

    private var transitions: Namespace.ID {
        namespace ?? ownNamespace
    }

    func body(content: Content) -> some View {
        content
            .environment(\.transitionNamespace, transitions)
            .sheet(item: $router.presentingSheet, onDismiss: router.onPresentationDismissed) { item in
                presentedContent(for: item, as: .sheet)
                    .presentationTransition(item.transition, in: transitions)
                    .ifLet(item.sheetOptions.detents) { view, detents in
                        view.presentationDetents(detents)
                    }
                    .presentationDragIndicator(item.sheetOptions.dragIndicator)
                    .sheetSizing(item.sheetOptions.sizing)
                    // Passing `false` here would override a screen inside the sheet that disables it.
                    .if(item.sheetOptions.isInteractiveDismissDisabled) { $0.interactiveDismissDisabled() }
            }
        #if os(iOS)
            .fullScreenCover(item: $router.presentingFullScreenCover, onDismiss: router.onPresentationDismissed) { item in
                presentedContent(for: item, as: .fullScreenCover)
                    .presentationTransition(item.transition, in: transitions)
            }
        #endif
    }

    @ViewBuilder
    private func presentedContent(
        for item: PresentedRoute<Destination>,
        as routeType: NavigationType
    ) -> some View {
        let child = router.routerFor(routeType: routeType, toShow: item.route)
        // A replace keeps the modal up; keying on the route rebuilds the content
        // instead of reusing the old route's view state.
        Group {
            switch item.navigation {
            case .bare:
                child.start(item.route)
                    .routerPresentations(child)
                    .environment(child)
            case let .stack(dismiss):
                RoutingView(child, root: item.route, dismissOptions: dismiss)
            }
        }
        .id(item.route)
    }
}

private extension View {
    /// `.automatic` adds nothing, so a sheet without a sizing is left as it was.
    @ViewBuilder
    func sheetSizing(_ sizing: SheetPresentationOptions.Sizing) -> some View {
        if #available(iOS 18, macOS 15, *) {
            switch sizing {
            case .automatic: self
            case .form: presentationSizing(.form)
            case .page: presentationSizing(.page)
            case .fitted: presentationSizing(.fitted)
            }
        } else {
            self
        }
    }
}

public extension View {
    /// Hosts a router's sheet and full-screen-cover presentations on this
    /// view, without introducing a `NavigationStack`.
    ///
    /// Use this when the presenting context owns its own navigation — a
    /// `NavigationSplitView`, a `TabView`, or a plain view. `RoutingView` uses
    /// the same modifier internally, so behavior is identical either way.
    func routerPresentations<Destination: Routable>(
        _ router: Router<Destination>
    ) -> some View {
        modifier(RouterPresentationsModifier(router: router))
    }
}
