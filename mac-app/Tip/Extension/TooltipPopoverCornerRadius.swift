import AppKit
import OSLog
import ObjectiveC

/// Makes the corners of the app's popovers less round than the macOS 26+ popover default (20 pt).
///
/// NSPopover has no public API for its corner radius. This replaces the private NSPopoverFrame method that builds
/// the popover's shape (outline, glass and clipping) from a corner radius, and lowers the radius. It applies to
/// every popover the app shows: the tooltip and the popover in Settings.
///
/// If the private method is missing or its signature has changed in a future macOS, nothing is replaced and the
/// popovers keep the system radius.
enum TooltipPopoverCornerRadius {
    static let radius: CGFloat = 6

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
                return original(
                    frame,
                    selector,
                    edge,
                    anchorPoint,
                    anchorSize,
                    insetForAnchor,
                    areasOfInterest,
                    min(radius, systemRadius)
                )
            }
        method_setImplementation(method, imp_implementationWithBlock(replacement))
    }()

    /// Call once at launch, before the first popover is shown.
    static func install() {
        _ = installOnce
    }
}
