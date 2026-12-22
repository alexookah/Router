# Migration

## From 2.x

1. `presentSheet` now shows a leading dismiss button by default, as `present` does. Pass `dismiss: nil` to a sheet that should have none, such as a small one with its own buttons.

Everything else in 3.0 is additive.

## From 1.x

1. `present(route:dismissOptions:)` and `presentSheet(route:options:dismissOptions:)` became `present(route:dismiss:)` and `presentSheet(route:dismiss:options:)`. `.sheetDismissOptions` is `nil`, `.fullScreenDismissOptions` is the default `.visible`, and `showDismissButton: false` is `nil`.
2. `replaceLast(with:)` is `replace(with:)`; replacing a presented modal now swaps its content in place.
3. `presentingSheet` and `presentingFullScreenCover` hold a `PresentedRoute`; read `presentingSheet?.route` where you read the route before.
4. `Routable` no longer requires `Identifiable`, and its default `id` is gone; define one if your code used `route.id`.
5. A route that builds its own navigation container, or wraps a UIKit controller with its own bar, returns `false` from `usesNavigationStack`; it is presented without a `RoutingView`.
6. `RoutingView(router) { $0.start(.home) }` still compiles; `RoutingView(router, root: .home)` is the shorter form.
7. `ownsNavigation` is now `usesNavigationStack` with the meaning inverted (default `true`; return `false` where you returned `true`), and `PresentedNavigation.own` is `.bare`. Update every override: a leftover `ownsNavigation` still compiles but is ignored, so that route silently gets a stack again.
