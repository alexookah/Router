//
//  MainTabView.swift
//  ExampleRouterDemo
//
//  Created by Alexandros Lykesas on 15/4/26.
//

import Router
import SwiftUI

enum AppTab: String, CaseIterable, Hashable {
    case home, stacking, profile, split, deepLinks
}

struct MainTabView: View {
    /// The selected tab, and a router per tab.
    @State private var tabRouter = AppTabRouter(selection: .home)

    /// The split tab drives two columns, so it keeps a `SplitRouter` of its own.
    @State private var splitRouter = SplitAppRouter(columnVisibility: .all)

    var body: some View {
        TabView(selection: $tabRouter.selection) {
            Tab("Home", systemImage: "house", value: AppTab.home) {
                RoutingView(tabRouter.router(for: .home), root: .home(.home))
            }

            Tab("Stacking", systemImage: "square.stack", value: AppTab.stacking) {
                RoutingView(tabRouter.router(for: .stacking), root: .stacking(.stacking))
            }

            Tab("Profile", systemImage: "person", value: AppTab.profile) {
                RoutingView(tabRouter.router(for: .profile), root: .profile(.profile))
            }

            Tab("Split", systemImage: "sidebar.left", value: AppTab.split) {
                SplitDemoView(router: splitRouter)
            }

            Tab("Deep Links", systemImage: "link", value: AppTab.deepLinks) {
                RoutingView(tabRouter.router(for: .deepLinks), root: .deepLinks(.deepLinks))
            }
        }
        .routerPresentations(tabRouter)
        .environment(tabRouter)
        .onDeepLink { url in
            handleDeepLink(url)
        }
    }

    private func handleDeepLink(_ url: URL) -> Bool {
        guard url.scheme == "routerdemo",
              let host = url.host else { return false }
        let path = url.pathComponents.dropFirst()

        switch host {
        case "home":
            select(.home)
            if let id = path.first {
                navigateAfterTabSwitch {
                    tabRouter.router(for: .home).push(route: .home(.detail(id)))
                }
            }
        case "profile":
            select(.profile)
            if path.first == "edit" {
                navigateAfterTabSwitch {
                    tabRouter.router(for: .profile).present(route: .profile(.editProfile))
                }
            }
        case "split":
            // routerdemo://split/article/7 → show it, as a sidebar row would
            // routerdemo://split/folder/2  → drill the sidebar column
            select(.split)
            splitRouter.popAllToRoot()
            if let kind = path.first, let id = path.dropFirst().first.flatMap({ Int($0) }) {
                navigateAfterTabSwitch {
                    switch kind {
                    case "article": splitRouter.show(.split(.article(id)))
                    case "folder": splitRouter.sidebarPath = [.split(.folder(id))]
                    default: break
                    }
                }
            }
        default:
            return false
        }
        return true
    }

    /// Selects `tab` at its root, with nothing presented over it.
    private func select(_ tab: AppTab) {
        tabRouter.selection = tab
        tabRouter.dismissAllFromRoot()
    }

    /// Delays navigation slightly to let the tab switch animation settle.
    @MainActor
    private func navigateAfterTabSwitch(_ action: @escaping @MainActor () -> Void) {
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(0.3))
            action()
        }
    }
}
