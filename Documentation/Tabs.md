# Tabs

## One route enum for the whole app

Use a single route enum wrapping per-feature routes. Every tab's router then takes the same routes, so any screen can be opened from any tab:

```swift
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
```

## TabRouter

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

`Tab` is SwiftUI's iOS 18 API. On iOS 17, use `.tabItem` and `.tag` on each `RoutingView`; the tab router works the same.

`TabRouter` is optional. A `@State` router per tab works too; you then hold the selected tab yourself.

## Navigating across tabs

A screen has two routers in its environment: its own tab's, and the tab router above it.

```swift
struct HomeView: View {
    @Environment(Router<AppRoute>.self) private var router
    @Environment(TabRouter<AppTab, AppRoute>.self) private var tabRouter

    var body: some View {
        // A profile screen in a sheet, without leaving this tab
        Button("View Profile") {
            router.presentSheet(route: .profile(.profile), target: .root)
        }

        // Switch to the profile tab
        Button("Go to Profile") {
            tabRouter.selection = .profile
        }

        // Switch tab, and navigate in it
        Button("Edit Profile") {
            tabRouter.selection = .profile
            tabRouter.router(for: .profile).push(route: .profile(.editProfile))
        }
    }
}
```

## Which tab is in view

`isActive` is true on the selected tab's router and on what it presents, and false on the other tabs and while something the tab router presents covers the tab. Read it to log screen views only for the tab in view. A router you create yourself starts inactive: call `setActive(true)` on it.

The tabs follow the tab router: `tabRouter.setActive(false)` turns them all off, for example while a lock screen covers the tab view, and `setActive(true)` turns the selected one on again.

One limit for now: a tab that shows a `SplitRoutingView` keeps its own `SplitRouter`. The tab router's router for that tab is not the one on screen, and a `SplitRouter`'s `sidebar` takes `setActive` separately.

## Hiding the tab bar

A route that returns `true` from `hidesTabBar` hides the tab bar while it is on top of a pushed stack:

```swift
enum HomeRoute: Routable {
    case home
    case reader

    var hidesTabBar: Bool {
        if case .reader = self { true } else { false }
    }
}
```

A wrapper enum forwards it to its child route, like `usesNavigationStack`.

Where the tab bar is a sidebar or a top bar, there is no bar for a pushed screen to hide. Turn `hidesTabBar` off there. With `.tabViewStyle(.sidebarAdaptable)` on iOS 18, that is regular width:

```swift
TabView(selection: $tabRouter.selection) { ... }
    .environment(\.allowsTabBarHiding, horizontalSizeClass != .regular)
```
