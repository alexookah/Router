# Router

<img src="assets/router-hero.jpg" alt="Router: type-safe navigation for SwiftUI" width="100%" />

Type-safe SwiftUI navigation you can drive from any view. One route enum covers pushes, sheets, full-screen covers, tabs, split views and deep links. Built on `@Observable`, for iOS 17+ and macOS 14+.

**[Get started](#get-started)** · [Navigate](#navigate) · [Tabs](#tabs) · [Deep links](#deep-links) · [Split views](#split-views) · [Guides](#guides)

<img width="320" alt="Router demo app" src="assets/demo.gif" />

## Why Router?

Most SwiftUI routing libraries scope navigation to a single `NavigationStack`. Router goes further:

- **Any screen, from anywhere** — Define a single route enum wrapping per-feature routes, and any screen can be pushed, presented as a sheet, or shown as a full-screen cover from any tab. No passing routers between views, no manual wiring.
- **Hierarchical navigation** — Routers form a parent-child chain when modals are presented. `NavigationTarget` lets you direct actions to any point in the hierarchy — present on the root, push on the parent, or stack on the deepest child.
- **Modern Swift** — Built on `@Observable` and `@Environment`, not legacy `ObservableObject` and `@EnvironmentObject`.
- **Deep linking with tab support** — Handle deep links that switch tabs and navigate within them, using a single `.onDeepLink` modifier.

## Get started

Four steps, about a minute.

**1. Add the package.** In Xcode, choose File > Add Package Dependencies and paste `https://github.com/alexookah/Router`. Or in `Package.swift`:

```swift
.package(url: "https://github.com/alexookah/Router.git", from: "3.0.0")
```

**2. List your screens in an enum.** Each case returns its view:

```swift
import Router
import SwiftUI

enum AppRoute: Routable {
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

**3. Show the first screen** with a `RoutingView`:

```swift
struct ContentView: View {
    @State private var router = Router<AppRoute>()

    var body: some View {
        RoutingView(router, root: .home)
    }
}
```

**4. Navigate from any screen.** The router is in the environment:

```swift
struct HomeView: View {
    @Environment(Router<AppRoute>.self) private var router

    var body: some View {
        List {
            Button("Push a detail") { router.push(route: .detail("42")) }
            Button("Settings in a sheet") { router.presentSheet(route: .settings) }
        }
    }
}
```

That is the whole setup. A sheet or cover gets a dismiss button and a router of its own, so `SettingsView` reads the router and navigates the same way.

## Navigate

```swift
router.push(route: .detail("42"))
router.presentSheet(route: .settings)
router.presentSheet(route: .settings, options: .init(detents: [.medium, .large]))
router.present(route: .settings)   // full-screen cover, iOS only

router.pop()                       // back one screen
router.popToRoot()                 // back to the first screen
router.dismiss()                   // close the sheet or cover this screen is in
router.dismissAllFromRoot()        // close everything, back to the first screen
```

Each sheet or cover gets a child router, so routers form a chain from the root to the top modal. `target:` sends a call to another router in that chain:

| Target | Router |
|--------|--------|
| `.current` | This one (default) |
| `.parent` | The one that presented this modal |
| `.child` | The modal this one is presenting |
| `.root` | The first in the chain |
| `.deepest` | The top modal |

```swift
router.push(route: .detail("1"), target: .parent)             // from inside a sheet, push underneath it
router.presentSheet(route: .settings, target: .root)          // from anywhere, present on the root
router.presentSheet(route: .detail("2"), target: .deepest)   // stack on top of whatever is open
```

Replacing the stack, zoom transitions and the rest of the verbs are in the [Navigation guide](Documentation/Navigation.md).

## Tabs

Wrap each feature's routes in one enum, so every tab takes the same routes:

```swift
enum AppRoute: Routable {
    case home(HomeRoute)
    case profile(ProfileRoute)

    func destination() -> some View {
        switch self {
        case let .home(route): route.destination()
        case let .profile(route): route.destination()
        }
    }
}

enum AppTab: Hashable { case home, profile }
```

`TabRouter` holds the selected tab and a router per tab:

```swift
struct MainTabView: View {
    @State private var tabRouter = TabRouter<AppTab, AppRoute>(selection: .home)

    var body: some View {
        TabView(selection: $tabRouter.selection) {
            Tab("Home", systemImage: "house", value: AppTab.home) {
                RoutingView(tabRouter.router(for: .home), root: .home(.home))
            }
            Tab("Profile", systemImage: "person", value: AppTab.profile) {
                RoutingView(tabRouter.router(for: .profile), root: .profile(.profile))
            }
        }
        .routerPresentations(tabRouter)   // what the tab router presents shows over the tabs
        .environment(tabRouter)
    }
}
```

```swift
tabRouter.selection = .profile                                  // switch tab
tabRouter.selectedRouter.push(route: .profile(.editProfile))    // navigate in the tab on screen
tabRouter.presentSheet(route: .home(.settings))                 // over the tabs
router.presentSheet(route: .profile(.profile), target: .root)   // a profile screen, without leaving this tab
```

Screens reach the tab router with `@Environment(TabRouter<AppTab, AppRoute>.self)`. More in the [Tabs guide](Documentation/Tabs.md).

## Deep links

`.onDeepLink` receives URLs from outside the app and `openURL` calls from inside it. Return `true` if you handled the URL, `false` to pass it to the system:

```swift
TabView(selection: $tabRouter.selection) {
    // tabs...
}
.onDeepLink { url in
    guard url.scheme == "myapp", let host = url.host else { return false }

    switch host {
    case "home":
        tabRouter.selection = .home
        if let id = url.pathComponents.dropFirst().first {
            tabRouter.selectedRouter.push(route: .home(.detail(id)))
        }
    case "profile":
        tabRouter.selection = .profile
    default:
        return false
    }
    return true
}
```

If a sheet may be open when a link arrives, close it first with `await tabRouter.dismissAllFromRoot(waitForAnimation: true)`, then navigate.

## Split views

`SplitRouter` drives a `NavigationSplitView`. It is a `Router` for the detail column, and its `sidebar` is a `Router` for the other, so both columns take the same verbs:

```swift
struct LibraryView: View {
    @State private var router = SplitRouter<AppRoute>()

    var body: some View {
        SplitRoutingView(router, sidebar: .folders, detail: .overview)
    }
}
```

```swift
router.show(.article(id))                  // a sidebar row's pick, shown in the detail column
router.push(route: .comments(id))          // drill within the detail column
router.sidebar.push(route: .folder(id))    // drill within the sidebar
router.presentSheet(route: .settings)      // over the whole screen
```

At compact width the two columns become one stack. Read the [Split views guide](Documentation/SplitView.md) before you ship an iPhone build.

## Guides

| Guide | What it covers |
|-------|----------------|
| [Navigation](Documentation/Navigation.md) | Every verb: pop, replace, reading the stack, sheet options, zoom transitions, `NavigationTarget` |
| [Presentations](Documentation/Presentations.md) | Dismiss buttons, UIKit controllers and other screens presented without a stack, hosting modals on any view |
| [Tabs](Documentation/Tabs.md) | `TabRouter` in depth: cross-tab routing, which tab is in view, hiding the tab bar, sidebars |
| [Split views](Documentation/SplitView.md) | `SplitRouter`: compact width, layout state, modals over the whole screen |
| [Migration](Documentation/Migration.md) | Moving from 1.x or 2.x |

## Example app

The `ExampleRouterDemo` Xcode project demonstrates all features with a 5-tab app built on `TabRouter`:

- **Home** — push navigation, full-screen covers, a pushed screen that hides the tab bar via `hidesTabBar`, zoom transitions from a row, cross-tab routing, UIKit controllers (share sheet, photo picker) presented bare via `usesNavigationStack`, and a sheet whose content you can swap two ways: `replace` (same identity, keeps the sheet and its detent) or re-present (a new sheet) — the presented controller's address shows which
- **Stacking** — present sheets on top of sheets using `target: .deepest`, dismiss all with `dismissAllFromRoot()`
- **Profile** — full-screen cover with dismiss button positioning
- **Split** — `SplitRoutingView` with a button per `SplitRouter` API: column pushes, sheets and covers from either column, and `popAllToRoot()`. Run it on iPad and on iPhone to see that a column's presentations work in both layouts
- **Deep Links** — tappable deep link URLs that trigger tab switching and navigation

To run it, open `ExampleRouterDemo/ExampleRouterDemo.xcodeproj` — the Router package is already included as a local dependency.

## Requirements

- iOS 17+
- macOS 14+
- Swift 6.0+ (Xcode 16 or later)

## License

MIT. See [LICENSE](LICENSE).

---

If you find Router useful, give it a :star: — it helps others discover the project.
