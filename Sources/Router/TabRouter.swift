import SwiftUI

/// The routing counterpart of a `TabView`: the selected tab, and a router per tab.
///
/// A `TabRouter` is a `Router` too, without a stack of its own. What it presents belongs to the app
/// rather than to a tab: shown with `.routerPresentations(tabRouter)` on the `TabView`, it stays open
/// when the tabs below it change.
@MainActor
@Observable
public final class TabRouter<Tab: Hashable, Destination: Routable>: Router<Destination> {
    public var selection: Tab {
        didSet {
            guard selection != oldValue else { return }
            router(for: oldValue).setActive(false)
            updateActiveTab()
        }
    }

    /// Created the first time a tab's router is asked for.
    @ObservationIgnored public private(set) var routers: [Tab: Router<Destination>] = [:]

    public init(selection: Tab) {
        self.selection = selection
        super.init(hasNavigationStack: false)
        setActive(true)
    }

    // MARK: - Tabs

    public var selectedRouter: Router<Destination> {
        router(for: selection)
    }

    public func router(for tab: Tab) -> Router<Destination> {
        if let router = routers[tab] { return router }
        let router = Router<Destination>()
        routers[tab] = router
        return router
    }

    /// Carries what is on screen to another tab: selects `tab` with `path` as its stack, and takes the tab
    /// it came from back to its root, without its sheet. For when the selected tab can no longer show its
    /// screen, as when the bar changes. The screens are built again in `tab`, so to only switch tabs set
    /// `selection`, which leaves every tab's stack alone.
    public func moveSelection(to tab: Tab, path: [Destination]) {
        selectedRouter.dismissAllFromRoot()
        router(for: tab).replaceStack(with: path)
        selection = tab
    }

    // MARK: - Presentations

    /// The router on top, so `target: .deepest` stacks on an open sheet whichever router presented it.
    override public var deepestRouter: Router<Destination> {
        isPresenting ? super.deepestRouter : selectedRouter.deepestRouter
    }

    @ObservationIgnored
    override public var presentingSheet: PresentedRoute<Destination>? {
        didSet { updateActiveTab() }
    }

    @ObservationIgnored
    override public var presentingFullScreenCover: PresentedRoute<Destination>? {
        didSet { updateActiveTab() }
    }

    /// The tabs follow the tab router: all off with it, and the selected one on again with it.
    override public func setActive(_ newValue: Bool) {
        super.setActive(newValue)
        updateActiveTab()
    }

    /// A covered tab is not in view: it turns inactive, and active again once the cover is gone.
    private func updateActiveTab() {
        selectedRouter.setActive(isActive && !isPresenting)
    }

    // MARK: - Reset

    /// Closes what is presented over the tabs, and takes the selected tab back to its root.
    @discardableResult
    override public func dismissAllFromRoot() -> Bool {
        let didDismiss = super.dismissAllFromRoot()
        return selectedRouter.dismissAllFromRoot() || didDismiss
    }

    /// Takes every tab back to its root, with nothing presented.
    public func resetAll() async {
        await dismissAllFromRoot(waitForAnimation: false)
        for router in routers.values {
            await router.dismissAllFromRoot(waitForAnimation: false)
        }
    }
}
