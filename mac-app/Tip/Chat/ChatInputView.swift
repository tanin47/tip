import AppKit
import SwiftUI

/// The chat's reply box: Return sends, Shift-Return starts a new line, and it grows with its text up to `maxLines`.
///
/// It wraps NSTextView instead of using a SwiftUI TextField, which can't tell Return from Shift-Return. NSTextView also
/// leaves Return to an input method that is composing text, e.g. Japanese, so Return confirms the text instead of
/// sending it.
struct ChatInputView: NSViewRepresentable {

    static let font = NSFont.systemFont(ofSize: NSFont.systemFontSize)
    static let lineHeight: CGFloat = ceil(NSLayoutManager().defaultLineHeight(for: font))
    static let maxLines: CGFloat = 8

    @Binding var text: String
    @Binding var height: CGFloat
    let onSubmit: () -> Void
    let onCancel: () -> Void

    func makeCoordinator() -> Coordinator {
        return Coordinator(self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSTextView.scrollableTextView()
        scrollView.drawsBackground = false
        scrollView.borderType = .noBorder
        scrollView.hasVerticalScroller = true
        scrollView.autohidesScrollers = true

        let textView = scrollView.documentView as! NSTextView
        textView.delegate = context.coordinator
        textView.font = Self.font
        textView.textColor = .labelColor
        textView.drawsBackground = false
        textView.isRichText = false
        textView.allowsUndo = true
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.textContainerInset = .zero
        textView.textContainer?.lineFragmentPadding = 0
        textView.string = text
        textView.setAccessibilityIdentifier("chat-input")

        // Focus the reply box once the window shows it.
        DispatchQueue.main.async {
            textView.window?.makeFirstResponder(textView)
        }
        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        context.coordinator.parent = self
        guard let textView = scrollView.documentView as? NSTextView else { return }
        if textView.string != text {
            textView.string = text
        }
        context.coordinator.updateHeight(of: textView)
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: ChatInputView

        init(_ parent: ChatInputView) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard let textView = notification.object as? NSTextView else { return }
            parent.text = textView.string
            updateHeight(of: textView)
        }

        func textView(_ textView: NSTextView, doCommandBy selector: Selector) -> Bool {
            switch selector {
            case #selector(NSResponder.insertNewline(_:)):
                if NSApp.currentEvent?.modifierFlags.contains(.shift) == true {
                    textView.insertNewlineIgnoringFieldEditor(nil)
                } else {
                    parent.onSubmit()
                }
                return true
            case #selector(NSResponder.cancelOperation(_:)):
                // Escape closes the chat, like elsewhere in Tip, instead of showing NSTextView's completions.
                parent.onCancel()
                return true
            default:
                return false
            }
        }

        /// Fits the box to its text, from one line to `maxLines`. Past that, it scrolls.
        func updateHeight(of textView: NSTextView) {
            guard let layoutManager = textView.layoutManager, let container = textView.textContainer else { return }
            layoutManager.ensureLayout(for: container)
            let textHeight = ceil(layoutManager.usedRect(for: container).height)
            let height = min(
                max(textHeight, ChatInputView.lineHeight),
                ChatInputView.lineHeight * ChatInputView.maxLines
            )
            if parent.height != height {
                DispatchQueue.main.async {
                    self.parent.height = height
                }
            }
        }
    }
}
