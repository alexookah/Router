# Navigation

Every verb a `Router` takes. New to Router? Start with [Get started](../README.md#get-started).

## Routes and the root view

A route is a `Routable` enum: each case returns its view from `destination()`.

`destination()` is main-actor isolated, so it can build view models as freely as views. Conformances need no annotation in any language mode or default isolation.

`RoutingView(router, root: .home)` hosts the stack. The closure form, `RoutingView(router) { $0.start(.home) }`, is there for roots that need more than a route, such as a toolbar or another modifier on the root screen: `RoutingView(router) { $0.start(.home).toolbar { … } }`.

## Push

```swift
router.push(route: .detail("123"))
router.push(route: .detail("123"), target: .root) // push on root router
```

## Sheet

```swift
router.presentSheet(route: .settings)                // with a leading dismiss button
router.presentSheet(route: .filters, dismiss: nil)   // without one: a small sheet with its own buttons
router.presentSheet(
    route: .settings,
    options: .init(detents: [.medium, .large], dragIndicator: .visible)
)
router.presentSheet(route: .settings, options: .init(sizing: .page)) // the large card on iPad, from iOS 18
router.presentSheet(route: .editor, options: .init(isInteractiveDismissDisabled: true)) // no swipe to dismiss
```

## Full-Screen Cover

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

## Pop & Dismiss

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

## Stack Manipulation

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

## Transitions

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

The button a sheet or cover shows is covered in [Presentations](Presentations.md#dismiss-button-options).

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
