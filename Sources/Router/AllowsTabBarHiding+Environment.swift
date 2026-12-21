import SwiftUI

public extension EnvironmentValues {
    /// Whether a route's `hidesTabBar` takes effect. Turn it off where the tab bar is a sidebar or
    /// top bar that stays beside pushed screens.
    @Entry var allowsTabBarHiding = true
}
