# Split views

`SplitRouter` and `SplitRoutingView` are the routing counterpart of a `NavigationSplitView`.

A `SplitRouter` *is* a `Router` — the one driving the detail column — that gained a sidebar:

```swift
enum AppRoute: Routable { ... }

let appRouter = SplitRouter<AppRoute>()

SplitRoutingView(appRouter, sidebar: .folders, detail: .overview)
```

So every surface uses `Router`'s own API, with no extra names to learn:

```swift
appRouter.show(.article(id))                   // the sidebar's pick (detail root)
appRouter.push(route: .article(id))            // detail column
appRouter.presentSheet(route: .settings)       // modal over the screen
appRouter.present(route: .editor)              // full-screen cover (iOS)
appRouter.dismissChild()
appRouter.path                                 // the detail stack

appRouter.sidebar.push(route: .folder(id))     // sidebar column
appRouter.sidebar.presentSheet(route: .filters)
appRouter.sidebar.replaceStack(with: [.folder(a), .folder(b)])
appRouter.sidebar.pop()                        // …pop (clamped)

appRouter.popAllToRoot()                       // both columns at once
```

Both columns are full routers and take the same verbs — there is one navigation vocabulary, `Router`'s. `sidebar` is the sidebar's; `detail` names the split router itself, so `appRouter.detail.push(route:)` is `appRouter.push(route:)`. `sidebarPath` remains as plain array access to `sidebar.path`, for reading and binding.

A view *inside* a column can also reach its own column's router without knowing which one it is — its `RoutingView` puts it in the environment:

```swift
struct FoldersView: View {
    @Environment(Router<AppRoute>.self) private var columnRouter

    var body: some View {
        Button("Filters") { columnRouter.presentSheet(route: .filters) }
    }
}
```

Both columns share one `Destination`, so any route can go to either.

A column's view *is* its route's `ViewType`, so a route value is all a root can be — there's one initializer, no closure form. Pick a root conditionally with an expression (`sidebar: hasFolders ? .folders : .empty`), and let the route's own destination read live state for anything dynamic.

## Compact width: the columns become one stack

At compact width SwiftUI collapses the split view into a *single* stack, formed by concatenating the columns:

```
sidebar root  →  sidebar path…  →  detail root  →  detail path…
```

Three consequences worth knowing before you ship an iPhone build:

- **Don't change the sidebar's stack in the update that moves to the detail column.** Collapsed, that is two changes to one stack at once: UIKit ends up without the sidebar's new level while SwiftUI counts it, and the next cancelled back-swipe replays pops and pushes to reconcile them. Drill the sidebar to follow a pick only while side by side, as below.
- **The detail root is a real screen.** `appRouter.push(route:)` from the sidebar lands *two* levels deep, so going back reaches the detail root rather than the sidebar. On iPad you never notice, because the detail root is permanently on screen in the other column.
- **`horizontalSizeClass` is the wrong tool inside a column.** A column reports its own width, so a narrow sidebar on a full-size iPad reads as `.compact` while both panes are visible.

For sidebar rows, use `show` instead of `push`. The pick becomes the detail column's root, so it is one level deep in either layout, a second pick replaces the first instead of stacking, and it stays in the detail column through a rotation or a fold:

```swift
appRouter.show(.article(id))           // the sidebar's pick
appRouter.push(route: .comments(id))   // drill within the detail column
appRouter.selection                    // the current pick, nil for the `detail:` route
```

When the sidebar should follow the pick — drilled to the folder the picked item lives in — derive its stack from the current pick, and apply it only while side by side: on each pick, and again when the split view expands. Don't store a drill to replay later; by then the pick may have changed.

```swift
func syncSidebar() {
    guard !appRouter.isCollapsed, let folders = foldersLeading(to: pick) else { return }
    appRouter.sidebar.replaceStack(with: folders.map { .folder($0) })
}

// after each pick, and:
.onChange(of: appRouter.isCollapsed) { syncSidebar() }
```

`SplitRoutingView` also publishes the window's size class as `isCollapsed`, for UI that should look different when collapsed.

## Layout state

`isCollapsed`, `preferredCompactColumn` and `columnVisibility` live on the router, not as `@State` alongside the view, so layout can be driven from wherever the router reaches — a coordinator, a deep link handler — without threading bindings:

```swift
appRouter.preferredCompactColumn = .detail   // reveal the detail pane
appRouter.columnVisibility = .all
```

They default to SwiftUI's own `.sidebar` and `.automatic`, and SwiftUI writes back to both as the user navigates. One gotcha worth knowing: a *bound* `.automatic` is not the same as an unbound `NavigationSplitView` — on iPad it starts the sidebar hidden. Set `columnVisibility = .all` when you want both columns from launch.

Set `preferredCompactColumn` explicitly alongside navigation that should be visible: SwiftUI does not reliably follow a column's own selection when that column has its own `NavigationStack`.

## Modals over the whole screen

Present them on the split router. Two things make that work as well as a dedicated surface would, both measured rather than assumed:

- A collapsed split view keeps **both** columns in the hierarchy, so the presentation shows whichever pane is visible.
- A full-screen cover presented from a column covers the **whole window**, not just that column.

Only one modal is on screen at a time regardless: UIKit presents one per view-controller chain, so a sheet raised while the other column already has one showing will not appear. Stack them with `target: .deepest`, which presents on the child router of the one already up.

> **Sidebar rows: prefer `List(selection:)`.** In compact width (iPhone, iPad Split View), `NavigationSplitView` only switches to the detail pane automatically when navigation comes from a `List` selection change. Plain `Button` rows swap state without moving the user, which reads as "nothing happened" on iPhone — if you use them, drive the `preferredCompactColumn` binding yourself. A clean pattern that keeps your coordinator in charge is a custom binding:
>
> ```swift
> List(selection: Binding(
>     get: { coordinator.selection },
>     set: { coordinator.select($0) }   // choreography lives in one place
> )) { ... }
> ```
>
> Also note a column reports **its own** width: an iPad sidebar is narrow enough to report `horizontalSizeClass == .compact` while the split view is showing both panes. Read the size class outside the split view if you need the window's.

## Presenting a whole split screen

A split screen shown as a sheet or cover is a bare presentation: the destination owns its `SplitRouter` and composes the `SplitRoutingView` itself. See [Bare presentations](Presentations.md#bare-presentations).
