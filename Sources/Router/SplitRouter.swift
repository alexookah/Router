import SwiftUI

/// The routing counterpart of a `NavigationSplitView`, used with ``SplitRoutingView``.
///
/// A `SplitRouter` *is* a ``Router`` — the one driving the detail column — so
/// `push`, `presentSheet` and `present` are `Router`'s own API, and modals
/// presented on it show over the whole screen in both layouts. ``sidebar`` is
/// a full `Router` too, so both columns take the same verbs.
///
/// One modal shows at a time; stack modals with `target: .deepest`.
///
/// `@Observable` is re-declared over the already-observable superclass —
/// without it the stored properties below mutate silently.
@MainActor
@Observable
public final class SplitRouter<Destination: Routable>: Router<Destination> {
    public init(
        parentRouter: Router<Destination>? = nil,
        columnVisibility: NavigationSplitViewVisibility = .automatic,
        preferredCompactColumn: NavigationSplitViewColumn = .sidebar
    ) {
        sidebar = Router<Destination>()
        super.init(parentRouter: parentRouter)
        self.columnVisibility = columnVisibility
        self.preferredCompactColumn = preferredCompactColumn
    }

    // MARK: - Columns

    /// Views inside the sidebar column also reach this as their column-local
    /// router via `@Environment(Router<Destination>.self)`.
    ///
    /// Deliberately parentless — the sidebar is a column, not a presentation
    /// of the split router, so `sidebar.dismiss()` is a no-op and
    /// `target: .root` from a sidebar-presented modal resolves to the
    /// sidebar, not the split router.
    public let sidebar: Router<Destination>

    public var detail: Router<Destination> {
        self
    }

    public var sidebarPath: [Destination] {
        get { sidebar.path }
        set { sidebar.path = newValue }
    }

    // MARK: - Layout

    /// Whether the split view is collapsed to a single pane (compact width).
    ///
    /// Maintained by ``SplitRoutingView``, which sits outside the split view
    /// and so sees the window's size class. Views inside a column must not
    /// derive this from `horizontalSizeClass`: a column reports its own width,
    /// so a narrow sidebar on a full-size iPad reads as `.compact` while both
    /// panes are visible.
    ///
    /// Collapsed, the columns share one stack
    /// (`sidebar root → sidebar path… → detail root → detail path…`). Don't
    /// change ``sidebar``'s stack in the update that moves to the detail
    /// column: UIKit's stack falls out of step with SwiftUI's, and a
    /// cancelled back-swipe replays pops and pushes to reconcile them. Drill
    /// the sidebar to follow a pick only while this is `false`, and again
    /// from the current pick when it turns `false`.
    public internal(set) var isCollapsed: Bool = false

    /// Which column a collapsed split view shows. SwiftUI writes back as the
    /// user navigates, but does not reliably follow a column's own selection
    /// when that column has its own `NavigationStack` — set it explicitly
    /// alongside the navigation that should be visible.
    public var preferredCompactColumn: NavigationSplitViewColumn = .sidebar

    /// Sidebar visibility in the expanded layout, defaulting to SwiftUI's own
    /// `.automatic`.
    ///
    /// Bound explicitly, `.automatic` is *not* the same as an unbound
    /// `NavigationSplitView`: measured on iPad, it starts the sidebar hidden.
    /// Set `.all` to show both columns from launch.
    public var columnVisibility: NavigationSplitViewVisibility = .automatic

    /// The sidebar's pick, shown as the detail column's root in place of the
    /// `detail` route given to ``SplitRoutingView``. Set it with ``show(_:)``.
    public internal(set) var selection: Destination?

    // MARK: - Navigation

    /// Shows `route` as the sidebar's pick. It replaces the previous pick, and
    /// anything pushed on it, rather than stacking. Use `push` to drill within
    /// the detail column.
    public func show(_ route: Destination) {
        popToRoot()
        selection = route
        preferredCompactColumn = .detail
    }

    public func popAllToRoot() {
        sidebar.popToRoot()
        sidebar.dismissChild()
        popToRoot()
        dismissChild()
        selection = nil
    }
}
