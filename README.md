# Router

<img src="assets/router-hero.svg" alt="Router" width="100%" />

A lightweight SwiftUI navigation library that decouples routing logic from views. Built on `@Observable` for iOS 17+.

<img width="320" height="703" alt="output_1776425725010" src="assets/demo.gif" />

## Why Router?

Most SwiftUI routing libraries scope navigation to a single `NavigationStack`. Router goes further:

- **Any screen, from anywhere** — Define a single route enum wrapping per-feature routes, and any screen can be pushed, presented as a sheet, or shown as a full-screen cover from any tab. No passing routers between views, no manual wiring.
- **Hierarchical navigation** — Routers form a parent-child chain when modals are presented. `NavigationTarget` lets you direct actions to any point in the hierarchy — present on the root, push on the parent, or stack on the deepest child.
- **Modern Swift** — Built on `@Observable` and `@Environment`, not legacy `ObservableObject` and `@EnvironmentObject`.
- **Deep linking with tab support** — Handle deep links that switch tabs and navigate within them, using a single `.onDeepLink` modifier.

## Features

- **Type-safe routing** via `Routable` enums — each case maps to a view
- **Push, sheet, and full-screen cover** navigation with one generic `Router<Destination>`
- **NavigationSplitView support** — `SplitRouter` is a `Router` driving the detail column, with `sidebar` a full `Router` for the other, so both columns take the same verbs. It owns the split view's layout state and reports `isCollapsed` for compact width
- **Presentation without a stack** — `.routerPresentations(_:)` hosts router-driven modals on any view that already has navigation above it
- **Bare presentations** — a route whose `usesNavigationStack` is `false` is presented without a `RoutingView`: split screens, views with their own `NavigationStack`, UIKit controllers
- **NavigationTarget** — route to `.current`, `.parent`, `.root`, or `.deepest` router in a hierarchy
- **TabView support** — `TabRouter` holds the selected tab and a router per tab. It is a `Router` too: what it presents shows over the tabs and stays open when they change
- **Cross-tab routing** — routers injected via `@Environment`, accessible from any child view
- **Sheet presentation options** — detents, drag indicator, interactive dismiss, sizing
- **Push falls back to a sheet on bare presentations** — a bare presentation hosts no stack, so `push` on its router (for example via `target: .deepest`) presents a sheet instead of showing nothing
- **Tab bar hiding** — a route declaring `hidesTabBar` hides the tab bar while it is on top of a pushed stack; `allowsTabBarHiding` turns that off where the bar is a sidebar
- **Zoom transitions** — a push, sheet, or cover zooms out of the view that opened it: `zoomSource(id:)` on the source, `transition: .zoom(sourceID:)` on the call
- **Configurable dismiss buttons** — a leading one by default; chosen per presentation: none, leading or trailing, and on pushed views within modals
- **Deep linking** — `.onDeepLink` modifier handles both external URLs and internal `openURL` calls
- **Automatic child router management** — modals get their own router, cleaned up on dismiss

## Requirements

- iOS 17+
- macOS 14+
- Swift 6.0+

## Installation

### Swift Package Manager

Add to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/alexookah/Router.git", from: "1.0.0")
]
```

Or in Xcode: File > Add Package Dependencies and paste the repository URL.

## Quick Start

### 1. Define your routes

```swift
import Router

enum HomeRoute: Routable {
    case home
    case detail(String)
    case settings

    func destination() -> some View {
        switch self {
        case .home: HomeView()
        case let .detail(id): DetailView(id: id)
        case .settings: SettingsView()
        }
    }
}
```

`destination()` is main-actor isolated, so it can build view models as freely as views. Conformances need no annotation in any language mode or default isolation.

### 2. Wrap your content in RoutingView

```swift
struct ContentView: View {
    @State var router = Router<HomeRoute>()

    var body: some View {
        RoutingView(router, root: .home)
    }
}
```

The closure form, `RoutingView(router) { $0.start(.home) }`, is there for roots that need more than a route, such as a toolbar or another modifier on the root screen: `RoutingView(router) { $0.start(.home).toolbar { … } }`.

### 3. Navigate from any child view

The router is automatically injected into the SwiftUI environment:

```swift
struct HomeView: View {
    @Environment(Router<HomeRoute>.self) var router

    var body: some View {
        Button("Show Detail") {
            router.push(route: .detail("123"))
        }

        Button("Open Settings Sheet") {
            router.presentSheet(
                route: .settings,
                options: .init(detents: [.medium, .large])
            )
        }

        Button("Open Settings Full Screen") {
            router.present(route: .settings)
        }
    }
}
```

## Navigation API

### Push

```swift
router.push(route: .detail("123"))
router.push(route: .detail("123"), target: .root) // push on root router
```

### Sheet

```swift
router.presentSheet(route: .settings)                // with a leading dismiss button
router.presentSheet(route: .filters, dismiss: nil)   // without one: a small sheet with its own buttons
router.presentSheet(
    route: .settings,
    options: .init(detents: [.medium, .large], dragIndicator: .visible)
)
router.presentSheet(route: .settings, options: .init(sizing: .page)) // the large card on iPad, from iOS 18
```

### Full-Screen Cover

> `present()` is iOS only. macOS has no full-screen cover equivalent — use `presentSheet(...)` on macOS.

```swift
router.present(route: .settings)
router.present(
    route: .settings,
    dismiss: .init(
        dismissButtonPosition: .left,
        showDismissButtonOnPush: true  // show X on views pushed within the modal
    )
)

// A route whose `usesNavigationStack` is false goes up bare, no RoutingView around it
router.present(route: .workspace)
```

### Pop & Dismiss

```swift
router.pop()                // go back one
router.pop(last: 3)         // go back three
router.popToRoot()           // clear the stack

router.dismissChild()        // dismiss current sheet/fullScreenCover
router.dismiss()             // ask parent to dismiss this modal
router.dismissOrPopToRoot() // smart dismiss
router.dismissSelfAndParent() // close the modal this modal was opened from (or just this one)
router.dismissAllFromRoot()  // dismiss entire hierarchy; returns whether anything was dismissed
await router.dismissAllFromRoot(waitForAnimation: true) // the same, then waits for the animation, so what you open next isn't dropped
```

### Stack Manipulation

```swift
router.replaceStack(with: [.home, .detail("1"), .detail("2")])
router.replace(with: .detail("3"))          // swap the top
router.replace(last: 2, with: .detail("3")) // collapse the last two
router.lastPathIs(.detail("3")) // true

router.rootDestination        // what the stack was started with
router.currentDestination     // top of the path, else the root
router.previousDestination    // what pop() would reveal
router.currentDestinationIs(.detail("3"))
```

### Transitions

A push, sheet, or cover can zoom out of the view that opened it. Mark the source with `zoomSource(id:)` and pass `.zoom` with the same id; the `RoutingView` supplies the namespace both ends share:

```swift
Button { router.push(route: .detail("42"), transition: .zoom(sourceID: "card")) } label: {
    CardLabel()
}
.zoomSource(id: "card")

router.present(route: .photo(id), transition: .zoom(sourceID: id))
router.presentSheet(route: .photo(id), transition: .zoom(sourceID: id))
```

Zooms work from iOS 18; earlier systems ignore them. A presentation keeps its transition through `replace`; a push keeps it while the route is on the path. Push transitions are keyed by route value, so two equal routes on the path share one. The source must sit inside the `RoutingView` (or `routerPresentations`) that shows the destination.

## Router Hierarchy

When you present a sheet or full-screen cover, Router automatically creates a **child router** for the modal. This forms a parent-child chain:

```
Root Router (tab)
  └── Child Router (sheet)
        └── Child Router (full-screen cover inside the sheet)
```

Each child has a reference to its parent. When a modal is dismissed, its child router is automatically cleaned up.

A router knows where it stands: `isRootRouter`, `presentation` (`.sheet` or `.fullScreenCover`; `nil` for a root), and `isDismissing` once its modal is on its way out. Check `isDismissing` after an `await` before navigating from a screen that may have closed meanwhile.

### NavigationTarget

`NavigationTarget` lets you direct navigation actions to any point in this hierarchy:

| Target | Description |
|--------|-------------|
| `.current` | This router (default) |
| `.parent` | The parent router |
| `.child` | The child router |
| `.root` | The top-most router in the chain |
| `.deepest` | The furthest child (leaf) in the chain |

```swift
// From inside a sheet, push on the parent's navigation stack
router.push(route: .detail("1"), target: .parent)

// From anywhere, present on the root router
router.presentSheet(route: .settings, target: .root)

// Stack a modal on top of an existing modal
router.presentSheet(route: .profile, target: .deepest)
```

This enables cross-tab routing and modal stacking without passing routers around manually.

## NavigationSplitView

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

### Compact width: the columns become one stack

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

### Layout state

`isCollapsed`, `preferredCompactColumn` and `columnVisibility` live on the router, not as `@State` alongside the view, so layout can be driven from wherever the router reaches — a coordinator, a deep link handler — without threading bindings:

```swift
appRouter.preferredCompactColumn = .detail   // reveal the detail pane
appRouter.columnVisibility = .all
```

They default to SwiftUI's own `.sidebar` and `.automatic`, and SwiftUI writes back to both as the user navigates. One gotcha worth knowing: a *bound* `.automatic` is not the same as an unbound `NavigationSplitView` — on iPad it starts the sidebar hidden. Set `columnVisibility = .all` when you want both columns from launch.

Set `preferredCompactColumn` explicitly alongside navigation that should be visible: SwiftUI does not reliably follow a column's own selection when that column has its own `NavigationStack`.

### Modals over the whole screen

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

### Presenting from containers without a stack

`RoutingView` bundles a `NavigationStack` with modal hosting. When the presenting view already sits inside navigation — a subview deep in a column, a `TabView`, a hand-rolled split view — attach just the modal hosting:

```swift
struct PartDetailView: View {
    @State private var photoRouter = Router<PhotoRoute>()

    var body: some View {
        content
            .routerPresentations(photoRouter)   // no extra NavigationStack
            .environment(photoRouter)
    }
}

photoRouter.present(route: .camera(partId: id))
```

### Bare presentations

Presented routes are normally wrapped in a `RoutingView` so they can push and present further. If a destination *is* a navigation container (a `NavigationSplitView`, or a view that builds its own `NavigationStack`), its route says so by returning `false` from `usesNavigationStack`, and the router presents it as-is:

```swift
enum AppRoute: Routable {
    var usesNavigationStack: Bool {
        switch self {
        case .fullScreenWorkspace, .taskTeam: false
        default: true
        }
    }
}

router.present(route: .fullScreenWorkspace)  // bare
router.presentSheet(route: .taskTeam)        // bare
```

The same goes for UIKit controllers wrapped in a `UIViewControllerRepresentable` that bring their own bar — `QLPreviewController`, `PHPickerViewController`, `EKEventEditViewController`, mail and message composers, `UIActivityViewController`. Inside a `RoutingView` they would sit under a `NavigationStack` they never asked for.

It is a property of the route, not of the call site: a destination either needs the stack or it does not. A wrapper enum (the cross-tab `AppRoute` below) forwards `usesNavigationStack` to its child route, like any per-route property; the default is `true`. `dismiss:` is ignored for such a route, since there is no bar to put the button in.

`replace` keeps the navigation it was opened with — swap only between routes that agree on it.

A bare presentation still gets a child router, injected as `@Environment(Router<AppRoute>.self)`, hosting that router's sheets and covers. So it can present on top of itself and close with `router.dismiss()` like any other presented screen; what it does not get is a `NavigationStack`.

This is also the shape for presenting a whole split screen: the destination owns a `SplitRouter` and composes the `SplitRoutingView` itself. That wrapper view is not boilerplate — it is the *session scope*: the one place above both columns where objects the columns share can be created, injected, and torn down with the presentation.

```swift
struct WorkspaceView: View {
    @State private var router = SplitRouter<AppRoute>()
    @State private var session = WorkspaceSession()

    var body: some View {
        SplitRoutingView(router, sidebar: .folders, detail: .overview)
            .environment(session)   // visible to both columns
    }
}

appRouter.present(route: .workspace)  // `.workspace` uses no navigation stack
```

## Tabs with TabRouter

`TabRouter` is the routing counterpart of a `TabView`. It holds the selected tab and creates a router per tab, the first time one is asked for:

```swift
enum AppTab: Hashable { case home, profile }

struct MainTabView: View {
    @State var tabRouter = TabRouter<AppTab, AppRoute>(selection: .home)

    var body: some View {
        TabView(selection: $tabRouter.selection) {
            Tab("Home", systemImage: "house", value: AppTab.home) {
                RoutingView(tabRouter.router(for: .home), root: .home(.home))
            }
            Tab("Profile", systemImage: "person", value: AppTab.profile) {
                RoutingView(tabRouter.router(for: .profile), root: .profile(.profile))
            }
        }
        .routerPresentations(tabRouter)   // what the tab router itself presents shows over the tabs
        .environment(tabRouter)
    }
}
```

```swift
tabRouter.selection = .profile                                   // switch tab
tabRouter.selectedRouter.push(route: .profile(.editProfile))     // navigate in the tab on screen
tabRouter.moveSelection(to: .home, path: [.home(.detail("1"))])  // carry what is on screen to another tab
tabRouter.presentSheet(route: .settings)                         // over the tabs: stays open when they change
tabRouter.presentSheet(route: .settings, target: .deepest)       // on top of whatever is open, a tab's sheet included
tabRouter.dismissAllFromRoot()                                   // close that, and take the selected tab to its root
await tabRouter.resetAll()                                       // every tab back to its root
```

A `TabRouter` is a `Router` too, without a stack of its own, so a sheet it presents belongs to the app rather than to one tab.

Ask the tab router for `target: .deepest`, not a tab's router: only the tab router sees a sheet over the tabs. With nothing open, `.deepest` is the selected tab, and the sheet then belongs to that tab.

**Which tab is in view.** `isActive` is true on the selected tab's router and on what it presents, and false on the other tabs and while something the tab router presents covers the tab. Read it to log screen views only for the tab in view. A router you create yourself starts inactive: call `setActive(true)` on it.

The tabs follow the tab router: `tabRouter.setActive(false)` turns them all off, for example while a lock screen covers the tab view, and `setActive(true)` turns the selected one on again.

One limit for now: a tab that shows a `SplitRoutingView` keeps its own `SplitRouter`. The tab router's router for that tab is not the one on screen, and a `SplitRouter`'s `sidebar` takes `setActive` separately.

**Sidebars.** Where the tab bar is a sidebar or a top bar, there is no bar for a pushed screen to hide. Turn `hidesTabBar` off there. With `.tabViewStyle(.sidebarAdaptable)` on iOS 18, that is regular width:

```swift
TabView(selection: $tabRouter.selection) { ... }
    .environment(\.allowsTabBarHiding, horizontalSizeClass != .regular)
```

## Cross-Tab Routing

Use a single route enum wrapping per-feature routes. Each tab gets its own router, and any view can navigate across tabs:

```swift
// Define a top-level route
enum AppRoute: Routable {
    case home(HomeRoute)
    case profile(ProfileRoute)
    case search(SearchRoute)

    func destination() -> some View {
        switch self {
        case let .home(route): route.destination()
        case let .profile(route): route.destination()
        case let .search(route): route.destination()
        }
    }
}

typealias AppRouter = Router<AppRoute>

// One router per tab
struct MainTabView: View {
    @State var homeRouter = AppRouter()
    @State var profileRouter = AppRouter()

    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                RoutingView(homeRouter, root: .home(.home))
            }
            Tab("Profile", systemImage: "person") {
                RoutingView(profileRouter, root: .profile(.profile))
            }
        }
    }
}

// From any child view — present a profile screen from the home tab
struct HomeView: View {
    @Environment(AppRouter.self) var router

    var body: some View {
        Button("View Profile") {
            router.presentSheet(route: .profile(.profile), target: .root)
        }
    }
}
```

## Deep Linking

The `.onDeepLink` modifier handles URLs from both external sources (Safari, push notifications) and internal `openURL` calls. Return `true` if the URL was handled, `false` to pass it to the system.

```swift
TabView(selection: $selectedTab) {
    // tabs...
}
.onDeepLink { url in
    guard url.scheme == "myapp",
          let host = url.host else { return false }

    switch host {
    case "home":
        selectedTab = .home
        if let id = url.pathComponents.dropFirst().first {
            homeRouter.push(route: .home(.detail(id)))
        }
    case "profile":
        selectedTab = .profile
    default:
        return false
    }
    return true
}
```

## Dismiss Button Options

The presenter chooses the dismiss button for the modal it shows, so pass the
options when presenting. `nil` is no button; `.visible` is a leading one:

```swift
// Cover or sheet with a dismiss button on the left (.visible is the default for both)
router.present(route: .settings)
router.presentSheet(route: .settings)

// Sheet without a button — a small one with its own buttons
router.presentSheet(route: .filters, dismiss: nil)

// Dismiss button on the right
router.present(route: .settings, dismiss: .init(dismissButtonPosition: .right))

// Cover without a button — the content closes itself
router.present(route: .settings, dismiss: nil)
```

The options describe a button that is shown — its position, and whether pushed
views inside the modal get it too. There is no hidden flag, so "no button" has
one spelling and cannot disagree with on-push settings.

A route that uses no navigation stack gets no dismiss button — it owns its chrome,
and closes itself with its own control, `router.dismiss()`, or
`@Environment(\.dismiss)`.

## Migration from 2.x

1. `presentSheet` now shows a leading dismiss button by default, as `present` does. Pass `dismiss: nil` to a sheet that should have none, such as a small one with its own buttons.

Everything else in 3.0 is additive.

## Migration from 1.x

1. `present(route:dismissOptions:)` and `presentSheet(route:options:dismissOptions:)` became `present(route:dismiss:)` and `presentSheet(route:dismiss:options:)`. `.sheetDismissOptions` is `nil`, `.fullScreenDismissOptions` is the default `.visible`, and `showDismissButton: false` is `nil`.
2. `replaceLast(with:)` is `replace(with:)`; replacing a presented modal now swaps its content in place.
3. `presentingSheet` and `presentingFullScreenCover` hold a `PresentedRoute`; read `presentingSheet?.route` where you read the route before.
4. `Routable` no longer requires `Identifiable`, and its default `id` is gone; define one if your code used `route.id`.
5. A route that builds its own navigation container, or wraps a UIKit controller with its own bar, returns `false` from `usesNavigationStack`; it is presented without a `RoutingView`.
6. `RoutingView(router) { $0.start(.home) }` still compiles; `RoutingView(router, root: .home)` is the shorter form.
7. `ownsNavigation` is now `usesNavigationStack` with the meaning inverted (default `true`; return `false` where you returned `true`), and `PresentedNavigation.own` is `.bare`. Update every override: a leftover `ownsNavigation` still compiles but is ignored, so that route silently gets a stack again.

## Example App

The `ExampleRouterDemo` Xcode project demonstrates all features with a 5-tab app:

- **Home** — push navigation, full-screen covers, a pushed screen that hides the tab bar via `hidesTabBar`, zoom transitions from a row, cross-tab routing, UIKit controllers (share sheet, photo picker) presented bare via `usesNavigationStack`, and a sheet whose content you can swap two ways: `replace` (same identity, keeps the sheet and its detent) or re-present (a new sheet) — the presented controller's address shows which
- **Stacking** — present sheets on top of sheets using `target: .deepest`, dismiss all with `dismissAllFromRoot()`
- **Profile** — full-screen cover with dismiss button positioning
- **Split** — `SplitRoutingView` with a button per `SplitRouter` API: column pushes, sheets and covers from either column, and `popAllToRoot()`. Run it on iPad and on iPhone to see that a column's presentations work in both layouts
- **Deep Links** — tappable deep link URLs that trigger tab switching and navigation

To run it, open `ExampleRouterDemo/ExampleRouterDemo.xcodeproj` — the Router package is already included as a local dependency.

## License

MIT

---

If you find Router useful, give it a :star: — it helps others discover the project.
