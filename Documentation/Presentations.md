# Presentations

Sheets and full-screen covers: the dismiss button they show, and the two cases where a presentation should not get the usual `NavigationStack`.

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

## Presenting from containers without a stack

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

## Bare presentations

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

It is a property of the route, not of the call site: a destination either needs the stack or it does not. A wrapper enum (the cross-tab `AppRoute` in [Tabs](Tabs.md)) forwards `usesNavigationStack` to its child route, like any per-route property; the default is `true`. `dismiss:` is ignored for such a route, since there is no bar to put the button in.

`replace` keeps the navigation it was opened with — swap only between routes that agree on it.

A bare presentation still gets a child router, injected as `@Environment(Router<AppRoute>.self)`, hosting that router's sheets and covers. So it can present on top of itself and close with `router.dismiss()` like any other presented screen; what it does not get is a `NavigationStack`. With no stack to push onto, `push` on its router (for example via `target: .deepest`) presents a sheet instead of showing nothing.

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
