import AppKit
import OSLog
import ObjectiveC

/// Makes the tooltip's corners less round than the macOS 26+ popover default (20 pt).
///
/// NSPopover has no public API for its corner radius. This replaces the private NSPopoverFrame method that builds
/// the popover's shape (outline, glass and clipping) from a corner radius, and lowers the radius only for popovers
/// that show the tooltip. Other popovers, such as the one in Settings, keep the system radius.
///
/// If the private method is missing or its signature has changed in a future macOS, nothing is replaced and the
/// tooltip keeps the system radius.
enum TooltipPopoverCornerRadius {
    static let radius: CGFloat = 6

    /// Set on the tooltip's content view so the replacement can tell the tooltip apart from other popovers.
    static let contentIdentifier = NSUserInterfaceItemIdentifier("tanin.tip.tooltip")

    private static let logger = Logger(subsystem: "tanin.tip", category: "TooltipPopoverCornerRadius")
    private static let selector = NSSelectorFromString(
        "_coreUIOptionsWithAnchorEdge:anchorPoint:anchorSize:shouldInsetForAnchor:areasOfInterest:cornerRadius:"
    )
    // Returns an object; takes an edge, anchor point, anchor size, inset flag, areas of interest and radius.
    private static let expectedTypeEncoding = "@76@0:8Q16{CGPoint=dd}24{CGSize=dd}40B56@60d68"

    private static let installOnce: Void = {
        guard let frameClass = NSClassFromString("NSPopoverFrame"),
            let method = class_getInstanceMethod(frameClass, selector),
            let encoding = method_getTypeEncoding(method),
            String(cString: encoding) == expectedTypeEncoding
        else {
            logger.info("NSPopoverFrame's shape method is missing or has changed. Using the system corner radius.")
            return
        }

        typealias Original =
            @convention(c) (AnyObject, Selector, UInt, CGPoint, CGSize, Bool, AnyObject?, CGFloat) -> AnyObject?
        let original = unsafeBitCast(method_getImplementation(method), to: Original.self)

        let replacement:
            @convention(block) (AnyObject, UInt, CGPoint, CGSize, Bool, AnyObject?, CGFloat) -> AnyObject? = {
                frame,
                edge,
                anchorPoint,
                anchorSize,
                insetForAnchor,
                areasOfInterest,
                systemRadius in
                let isTooltip = (frame as? NSView)?.subviews.contains { $0.identifier == contentIdentifier } ?? false
                let cornerRadius = isTooltip ? min(radius, systemRadius) : systemRadius
                return original(
                    frame,
                    selector,
                    edge,
                    anchorPoint,
                    anchorSize,
                    insetForAnchor,
                    areasOfInterest,
                    cornerRadius
                )
            }
        method_setImplementation(method, imp_implementationWithBlock(replacement))
    }()

    /// Call once at launch, before the first tooltip is shown.
    static func install() {
        _ = installOnce
    }
}
