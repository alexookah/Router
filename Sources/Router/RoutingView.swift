import SwiftUI

public struct RoutingView<Content: View, Destination: Routable>: View {
    @Bindable var router: Router<Destination>
    @Environment(\.allowsTabBarHiding) private var allowsTabBarHiding
    private let rootContent: (Router<Destination>) -> Content
    @Namespace private var transitions
    @State private var hideTabBar = false

    /// The route this stack is rooted at, when built from one. A new route is a
    /// new root screen, with fresh `@State`, not the old one updated in place.
    private let root: Destination?

    /// The dismiss button for this stack, or `nil` for none. Set by
    /// `RouterPresentationsModifier` for the content it presents; a
    /// `RoutingView` built anywhere else shows no button unless asked.
    private let dismissOptions: DismissButtonPresentationOptions?

    public init(
        _ router: Router<Destination>,
        dismissOptions: DismissButtonPresentationOptions? = nil,
        @ViewBuilder content: @escaping (Router<Destination>) -> Content
    ) {
        self.router = router
        self.dismissOptions = dismissOptions
        root = nil
        rootContent = content
    }

    /// A stack rooted at `root` — the common case. The closure form is for
    /// content that needs more than a route.
    public init(
        _ router: Router<Destination>,
        root: Destination,
        dismissOptions: DismissButtonPresentationOptions? = nil
    ) where Content == Destination.ViewType {
        self.router = router
        self.dismissOptions = dismissOptions
        self.root = root
        rootContent = { $0.start(root) }
    }

    /// The same button on pushed views, only when the options ask for it.
    private var pushDismissOptions: DismissButtonPresentationOptions? {
        dismissOptions?.showDismissButtonOnPush == true ? dismissOptions : nil
    }

    /// Whether the screen on top asks for the tab bar to go, where the layout allows it.
    private var tabBarHidden: Bool {
        allowsTabBarHiding && (router.path.last?.hidesTabBar ?? false)
    }

    public var body: some View {
        NavigationStack(path: $router.path) {
            rootContent(router)
                .id(root)
                .ifLet(dismissOptions) { view, options in
                    view.toolbar {
                        DismissToolbar(
                            dismissOptions: options,
                            dismissAction: router.dismissOrPopToRoot
                        )
                    }
                }
                .navigationDestination(for: Destination.self) { route in
                    route.destination()
                        .presentationTransition(router.pushTransitions[route], in: transitions)
                        .ifLet(pushDismissOptions) { view, options in
                            view.toolbar {
                                DismissToolbar(
                                    dismissOptions: options,
                                    dismissAction: router.dismissOrPopToRoot
                                )
                            }
                        }
                }
        }
        #if os(iOS)
        .toolbar(hideTabBar ? .hidden : .visible, for: .tabBar)
        #endif
        // `initial`: a stack can appear with a path already on it, set by a link or a tab move.
        .onChange(of: tabBarHidden, initial: true) { _, hidden in
            withAnimation(.easeInOut(duration: 0.3)) {
                hideTabBar = hidden
            }
        }
        .modifier(RouterPresentationsModifier(router: router, namespace: transitions))
        .environment(\.transitionNamespace, transitions)
        .environment(router)
    }
}
