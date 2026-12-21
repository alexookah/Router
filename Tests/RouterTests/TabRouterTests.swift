@testable import Router
import SwiftUI
import Testing

@MainActor
@Suite("Tab router")
struct TabRouterTests {
    private enum TestTab {
        case first
        case second
    }

    private let tabRouter = TabRouter<TestTab, TestRoute>(selection: .first)

    private var first: Router<TestRoute> {
        tabRouter.router(for: .first)
    }

    private var second: Router<TestRoute> {
        tabRouter.router(for: .second)
    }

    @Test("a tab keeps its router")
    func stableRouters() {
        #expect(first === tabRouter.router(for: .first))
        #expect(first !== second)
    }

    @Test("only the selected tab's router is active")
    func activeRouter() {
        #expect(first.isActive)
        #expect(!second.isActive)

        tabRouter.selection = .second

        #expect(!first.isActive)
        #expect(second.isActive)
    }

    @Test("moving the selection opens the path there and leaves the old tab at its root, with no sheet")
    func moveSelection() {
        first.push(route: .settings)
        first.presentSheet(route: .detail("1"))
        second.push(route: .profile)

        tabRouter.moveSelection(to: .second, path: [.home, .settings])

        #expect(tabRouter.selection == .second)
        #expect(second.path == [.home, .settings])
        #expect(first.isFullyAtRoot)
    }

    @Test("a covered tab is inactive until the sheet over the tabs closes")
    func ownSheetDeactivatesTheTab() {
        tabRouter.presentSheet(route: .profile)
        let sheet = tabRouter.routerFor(routeType: .sheet, toShow: .profile)
        #expect(sheet.isActive)
        #expect(!first.isActive)

        sheet.dismiss()
        #expect(first.isActive)
    }

    @Test("switching the tab router off switches its tabs off, until it is on again")
    func activeStateReachesTheTabs() {
        tabRouter.setActive(false)
        #expect(!first.isActive)

        tabRouter.selection = .second
        #expect(!second.isActive)

        tabRouter.presentSheet(route: .profile)
        tabRouter.dismissChild()
        #expect(!second.isActive)

        tabRouter.setActive(true)
        #expect(second.isActive)
        #expect(!first.isActive)
    }

    @Test("the deepest router is the one on top, whichever router presented it")
    func deepestRouter() {
        #expect(tabRouter.deepestRouter === first)

        first.presentSheet(route: .settings)
        let tabSheet = first.routerFor(routeType: .sheet, toShow: .settings)
        #expect(tabRouter.deepestRouter === tabSheet)
        first.dismissChild()

        tabRouter.presentSheet(route: .profile)
        let ownSheet = tabRouter.routerFor(routeType: .sheet, toShow: .profile)
        #expect(tabRouter.deepestRouter === ownSheet)
    }

    @Test("a sheet over the tabs stays open, with its screens, when the tab below it changes")
    func ownSheetSurvivesTabChange() {
        tabRouter.presentSheet(route: .profile)
        let sheet = tabRouter.routerFor(routeType: .sheet, toShow: .profile)
        sheet.push(route: .detail("1"))

        tabRouter.moveSelection(to: .second, path: [])

        #expect(tabRouter.deepestRouter === sheet)
        #expect(sheet.path == [.detail("1")])
        #expect(!second.isActive)
    }

    @Test("dismissing all closes the sheet over the tabs and the selected tab's screens")
    func dismissAll() {
        first.push(route: .settings)
        tabRouter.presentSheet(route: .profile)

        #expect(tabRouter.dismissAllFromRoot())

        #expect(!tabRouter.isPresenting)
        #expect(first.isFullyAtRoot)
        #expect(!tabRouter.dismissAllFromRoot())
    }

    @Test("resetting takes every tab back to its root, not only the selected one")
    func resetAll() async {
        first.push(route: .settings)
        second.push(route: .profile)
        second.presentSheet(route: .detail("1"))
        tabRouter.presentSheet(route: .profile)

        await tabRouter.resetAll()

        #expect(!tabRouter.isPresenting)
        #expect(first.isFullyAtRoot)
        #expect(second.isFullyAtRoot)
    }

    @Test("a TabView binds to the selection and hosts what the tab router presents")
    func tabViewConstructs() {
        struct Tabs: View {
            @State var tabRouter = TabRouter<TestTab, TestRoute>(selection: .first)

            var body: some View {
                TabView(selection: $tabRouter.selection) {
                    RoutingView(tabRouter.router(for: .first), root: .home).tag(TestTab.first)
                    RoutingView(tabRouter.router(for: .second), root: .settings).tag(TestTab.second)
                }
                .routerPresentations(tabRouter)
                .environment(tabRouter)
            }
        }
        _ = Tabs()
    }
}
