import SwiftUI

public struct SheetPresentationOptions: Equatable {
    /// SwiftUI's `PresentationSizing` values. Those are one type each and not comparable, so they can't be stored here.
    public enum Sizing {
        case automatic
        /// On iPad, what a sheet already gets from `automatic`.
        case form
        case page
        /// Follows the content's own size. A screen in a navigation stack has none, and on iPad the sheet collapses.
        case fitted
    }

    public var detents: Set<PresentationDetent>?
    public var dragIndicator: Visibility
    public var isInteractiveDismissDisabled: Bool
    /// Shows where a sheet doesn't fill the screen, as on iPad. From iOS 18 and macOS 15; earlier systems ignore it.
    public var sizing: Sizing

    public init(
        detents: Set<PresentationDetent>? = nil,
        dragIndicator: Visibility = .automatic,
        isInteractiveDismissDisabled: Bool = false,
        sizing: Sizing = .automatic
    ) {
        self.detents = detents
        self.dragIndicator = dragIndicator
        self.isInteractiveDismissDisabled = isInteractiveDismissDisabled
        self.sizing = sizing
    }
}

/// How a dismiss button looks, for a presentation that shows one. Whether
/// there is a button is the optional at the use site — `.stack(dismiss: nil)`,
/// `RoutingView(router, dismissOptions: nil)` — so nothing here can disagree
/// with it.
public struct DismissButtonPresentationOptions: Equatable {
    public enum ButtonPosition: Equatable {
        case left, right
    }

    public var dismissButtonPosition: ButtonPosition

    /// Also show the button on views pushed inside the modal, where the back
    /// button would otherwise be the only way out.
    public var showDismissButtonOnPush: Bool

    public init(
        dismissButtonPosition: ButtonPosition = .left,
        showDismissButtonOnPush: Bool = false
    ) {
        self.dismissButtonPosition = dismissButtonPosition
        self.showDismissButtonOnPush = showDismissButtonOnPush
    }

    /// A dismiss button on the leading edge — the default for sheets and full-screen covers.
    public static var visible: DismissButtonPresentationOptions {
        .init()
    }
}
