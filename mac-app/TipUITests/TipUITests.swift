import XCTest

final class TipUITests: XCTestCase {

    let pasteBoard = NSPasteboard.general
    let app = XCUIApplication()

    lazy var popovers: XCUIElementQuery = {
        return app.popovers
    }()

    // The app only runs ~/Library/Application Scripts/tanin.tip/provider.script, and this sandboxed runner can't write
    // there. The debug scheme's Test pre-action installs a dispatcher as provider.script, and the dispatcher runs the
    // provider each test drops here, inside the runner's own container. See uitest_provider.sh.
    static let selectedProvider = URL(fileURLWithPath: NSHomeDirectory())
        .appendingPathComponent("tip-uitest/provider.rb")

    override func setUp() {
        pasteBoard.clearContents()
        pasteBoard.setString("", forType: .string)
        try? FileManager.default.removeItem(at: Self.selectedProvider)
    }

    override func tearDown() {
        app.terminate()
    }

    func testBundleId() {
        launch(withName: "bundle_id_provider")

        let components = popovers.getLabel(rowIndex: 0).split(separator: " ")
        XCTAssertEqual("Return", components[0])
        XCTAssertEqual("TestInput", components[1])
        XCTAssertEqual("--bundle-identifier", components[2])
        XCTAssertNotNil(components[3].range(of: "^[a-zA-Z0-9]+(\\.[a-zA-Z0-9]+)+$", options: .regularExpression))
    }

    func testGoodProviderClickingOnText() {
        launch(withName: "good_provider")
        XCTAssertEqual("Return TestInput", popovers.getLabel(rowIndex: 0))
        popovers.click(rowIndex: 0)
        assertPasteboard("Return TestInput")
    }

    func testFirstRowIsSelectedAsDefault() {
        launch(withName: "good_provider")
        XCTAssertEqual("Return TestInput", popovers.getLabel(rowIndex: 0))
        app.typeKey(XCUIKeyboardKey.`return`, modifierFlags: XCUIElement.KeyModifierFlags.init())
        assertPasteboard("Return TestInput")
    }

    func testMovingSelectionWithCtrlNAndCtrlP() {
        launch(withName: "good_provider")
        XCTAssertEqual("Return TestInput", popovers.getLabel(rowIndex: 0))
        app.typeKey("n", modifierFlags: .control)
        app.typeKey("n", modifierFlags: .control)
        app.typeKey("p", modifierFlags: .control)
        app.typeKey(XCUIKeyboardKey.`return`, modifierFlags: XCUIElement.KeyModifierFlags.init())
        assertPasteboard("Value TestInput")
    }

    func testMovingSelectionWithJAndK() {
        launch(withName: "good_provider")
        XCTAssertEqual("Return TestInput", popovers.getLabel(rowIndex: 0))
        app.typeKey("j", modifierFlags: [])
        app.typeKey("j", modifierFlags: [])
        app.typeKey("k", modifierFlags: [])
        app.typeKey(XCUIKeyboardKey.`return`, modifierFlags: XCUIElement.KeyModifierFlags.init())
        assertPasteboard("Value TestInput")
    }

    func testGoodProviderClickingOnTextWithLabel() {
        launch(withName: "good_provider")
        XCTAssertEqual("{\n  \"input\": \"TestInput\",\n  \"other\": true\n}", popovers.getLabel(rowIndex: 1))
        popovers.click(rowIndex: 1)
        assertPasteboard("Value TestInput")
    }

    func testGoodProviderClickingOnURL() {
        launch(withName: "good_provider")
        XCTAssertEqual("Go to TestInput", popovers.getLabel(rowIndex: 2))
        popovers.click(rowIndex: 2)
        assertPasteboard("tanintip://TestInput")
    }

    func testGoodProviderClickingOnExecute() {
        launch(withName: "good_provider")

        XCTAssertEqual("Execute TestInput", popovers.getLabel(rowIndex: 3))
        popovers.click(rowIndex: 3)

        waitForRowLabel("Reexecute --execute test test2", rowIndex: 1)
        popovers.click(rowIndex: 1)

        waitForRowLabel("Result --execute reexecute", rowIndex: 0)
        popovers.click(rowIndex: 0)
        assertPasteboard("Result --execute reexecute")
    }

    func testGoodProviderClickingOnExecuteEmpty() {
        launch(withName: "execute_empty_provider")

        XCTAssertEqual("Execute TestInput", popovers.getLabel(rowIndex: 0))
        popovers.click(rowIndex: 0)

        assertPasteboard("from_execute:--execute_testempty")

        waitFor(app.popovers.element, "exists == false")
    }

    func testProviderAutoExecuteOnText() {
        launch(withName: "auto_execute_text_provider")
        assertPasteboard("Return Auto TestInput")
    }

    func testProviderAutoExecuteOnUrl() {
        launch(withName: "auto_execute_url_provider", expectPopover: false)
        assertPasteboard("tanintip://auto-TestInput")
    }

    func testNoProvider() throws {
        throw XCTSkip(
            "The UI test dispatcher is always installed as provider.script, so a missing provider can't be simulated."
        )
    }

    func testNoTip() {
        launch(withName: "empty_provider")
        XCTAssertEqual("No Tips. You can customize your Tips in Settings.", popovers.getNoticeLabel())

        popovers.clickNoticeButton()
        XCTAssertTrue(app.windows["Built-in Tips"].waitForExistence(timeout: 3))
    }

    func testProviderUnexecutable() throws {
        throw XCTSkip(
            "The UI test dispatcher installed as provider.script is always executable, so this case can't be simulated."
        )
    }

    func testProvideMalformedJson() {
        launch(withName: "malformed_json_provider")
        XCTAssertEqual(
            "Malformed JSON returned from the provider script. Open Log to debug.",
            popovers.getNoticeLabel()
        )

        popovers.clickNoticeButton()
        XCTAssertTrue(app.windows["Incoming Logs"].waitForExistence(timeout: 3))
    }

    func testErrorProvider() {
        launch(withName: "error_provider")
        let label = popovers.getNoticeLabel()
        XCTAssertTrue(label.hasPrefix("The custom script's execution has error"), label)
        XCTAssertTrue(label.hasSuffix("Open Log to debug"), label)

        popovers.clickNoticeButton()
        XCTAssertTrue(app.windows["Incoming Logs"].waitForExistence(timeout: 3))
    }

    func testLargeOutputProvider() {
        launch(withName: "large_output_provider")
        XCTAssertEqual("Large TestInput", popovers.getLabel(rowIndex: 0))
        popovers.click(rowIndex: 0)
        assertPasteboard(String(repeating: "x", count: 300_000))
    }

    func testProviderLeavingBackgroundProcess() {
        launch(withName: "background_process_provider")
        XCTAssertEqual("Background TestInput", popovers.getLabel(rowIndex: 0))
    }

    func testSlowProviderTimesOut() {
        launch(withName: "slow_provider", extraArguments: ["-scriptTimeout", "1"])
        XCTAssertEqual(
            "The custom script's execution has timed out. The limit is 15s. Please try again...",
            popovers.getNoticeLabel()
        )
    }

    func testChatShowsTheStreamedReplyAndContinues() {
        launch(withName: "chat_provider")
        XCTAssertEqual("Revise TestInput", popovers.getLabel(rowIndex: 0))
        popovers.click(rowIndex: 0)

        let window = app.windows["Revise TestInput"]
        XCTAssertTrue(window.waitForExistence(timeout: 5))
        XCTAssertTrue(window.staticTexts["Please revise TestInput"].waitForExistence(timeout: 3))

        let reply = window.staticTexts.matching(identifier: "chat-reply").element(boundBy: 0)
        waitFor(reply, "value == 'Revised TestInput'", timeout: 5)

        window.buttons["chat-copy"].firstMatch.click()
        assertPasteboard("Revised TestInput")

        let input = window.textViews["chat-input"]
        input.click()
        input.typeText("Shorter\r")

        XCTAssertTrue(window.staticTexts["Shorter"].waitForExistence(timeout: 3))
        let secondReply = window.staticTexts.matching(identifier: "chat-reply").element(boundBy: 1)
        waitFor(secondReply, "value == 'Reply to Shorter in session-1'", timeout: 5)
    }

    func testChatReturnSendsAndShiftReturnAddsALine() {
        launch(withName: "chat_provider")
        popovers.click(rowIndex: 0)

        let window = app.windows["Revise TestInput"]
        XCTAssertTrue(window.waitForExistence(timeout: 5))
        let reply = window.staticTexts.matching(identifier: "chat-reply").element(boundBy: 0)
        waitFor(reply, "value == 'Revised TestInput'", timeout: 5)

        let input = window.textViews["chat-input"]
        input.click()
        input.typeText("First")
        input.typeKey(.return, modifierFlags: .shift)
        input.typeText("Second")
        XCTAssertEqual("First\nSecond", input.value as? String)

        input.typeKey(.return, modifierFlags: [])
        XCTAssertTrue(window.staticTexts["First\nSecond"].waitForExistence(timeout: 3))
        let secondReply = window.staticTexts.matching(identifier: "chat-reply").element(boundBy: 1)
        waitUntil(
            NSPredicate(format: "value == %@", "Reply to First\nSecond in session-1"),
            secondReply,
            timeout: 5,
            file: #filePath,
            line: #line
        )
        XCTAssertEqual("", input.value as? String)
    }

    func testChatRendersMarkdownReplies() {
        launch(withName: "chat_provider")
        popovers.click(rowIndex: 0)

        let window = app.windows["Revise TestInput"]
        XCTAssertTrue(window.waitForExistence(timeout: 5))
        let reply = window.staticTexts.matching(identifier: "chat-reply").element(boundBy: 0)
        waitFor(reply, "value == 'Revised TestInput'", timeout: 5)

        let input = window.textViews["chat-input"]
        input.click()
        input.typeText("markdown\r")

        // Each block is its own text, without the markdown syntax.
        XCTAssertTrue(window.staticTexts["Heading"].waitForExistence(timeout: 5))
        XCTAssertTrue(window.staticTexts["Some bold text and code.\nA second line."].exists)
        XCTAssertTrue(window.staticTexts["First item"].exists)
        XCTAssertTrue(window.staticTexts["•"].exists)
        XCTAssertTrue(window.staticTexts["2."].exists)
        XCTAssertTrue(window.staticTexts["A quote"].exists)
        XCTAssertTrue(window.staticTexts["let x = 1"].exists)
        XCTAssertTrue(window.staticTexts["Value"].exists)
        XCTAssertFalse(window.staticTexts["# Heading"].exists)
    }

    func testChatShowsTheActivityUntilTheReplyArrives() {
        launch(withName: "chat_provider")
        popovers.click(rowIndex: 0)

        let window = app.windows["Revise TestInput"]
        XCTAssertTrue(window.waitForExistence(timeout: 5))
        let reply = window.staticTexts.matching(identifier: "chat-reply").element(boundBy: 0)
        waitFor(reply, "value == 'Revised TestInput'", timeout: 5)

        let input = window.textViews["chat-input"]
        input.click()
        input.typeText("activity\r")

        XCTAssertTrue(window.staticTexts["Reading notes.txt"].waitForExistence(timeout: 3))
        XCTAssertTrue(window.staticTexts["Done reading"].waitForExistence(timeout: 5))
        waitFor(window.staticTexts["Reading notes.txt"], "exists == false")
    }

    func testChatCollapsesALongMessage() {
        launch(withName: "chat_provider")
        popovers.click(rowIndex: 0)

        let window = app.windows["Revise TestInput"]
        XCTAssertTrue(window.waitForExistence(timeout: 5))
        let reply = window.staticTexts.matching(identifier: "chat-reply").element(boundBy: 0)
        waitFor(reply, "value == 'Revised TestInput'", timeout: 5)
        // The short first message isn't collapsed.
        XCTAssertFalse(window.links["chat-expand"].exists)

        let longMessage = (1...20).map { "Line \($0)" }.joined(separator: "\n")
        pasteBoard.clearContents()
        pasteBoard.setString(longMessage, forType: .string)
        let input = window.textViews["chat-input"]
        input.click()
        input.typeKey("v", modifierFlags: .command)
        input.typeText("\r")

        // A link-style button shows up as a link.
        let expand = window.links["chat-expand"]
        XCTAssertTrue(expand.waitForExistence(timeout: 3))
        XCTAssertEqual("Show more", expand.label)
        // Some versions of macOS show selectable text to accessibility more than once, so take the first.
        let message = window.staticTexts.matching(NSPredicate(format: "value BEGINSWITH 'Line 1'")).firstMatch
        let collapsedHeight = message.frame.height

        expand.click()
        waitFor(expand, "label == 'Show less'")
        XCTAssertGreaterThan(message.frame.height, collapsedHeight * 2)

        expand.click()
        waitFor(expand, "label == 'Show more'")
        XCTAssertEqual(collapsedHeight, message.frame.height, accuracy: 1)
    }

    func testChatStopsFollowingTheReplyAfterScrollingUp() {
        launch(withName: "chat_provider")
        popovers.click(rowIndex: 0)

        let window = app.windows["Revise TestInput"]
        XCTAssertTrue(window.waitForExistence(timeout: 5))
        let reply = window.staticTexts.matching(identifier: "chat-reply").element(boundBy: 0)
        waitFor(reply, "value == 'Revised TestInput'", timeout: 5)

        let input = window.textViews["chat-input"]
        input.click()
        input.typeText("stream\r")

        let scrollView = window.scrollViews.firstMatch
        // Each streamed line is a paragraph of its own.
        XCTAssertTrue(window.staticTexts["Streamed line 15"].waitForExistence(timeout: 5))

        // Scroll back up to the first message while the reply still streams.
        scrollView.scroll(byDeltaX: 0, deltaY: 5000)
        // Some versions of macOS show selectable text to accessibility more than once, so take the first.
        let firstMessage = window.staticTexts["Please revise TestInput"].firstMatch
        let allFirstMessages = window.staticTexts.matching(identifier: "Please revise TestInput")
        if allFirstMessages.count > 1 {
            print("More than one match for the first message:\n\(allFirstMessages.debugDescription)")
        }
        XCTAssertTrue(scrollView.frame.contains(firstMessage.frame))

        // The chat stays where you scrolled to until the reply ends.
        XCTAssertTrue(window.staticTexts["Streamed line 40"].waitForExistence(timeout: 10))
        XCTAssertTrue(window.buttons["chat-send"].waitForExistence(timeout: 3))
        XCTAssertTrue(scrollView.frame.contains(firstMessage.frame))

        // Sending a message goes back to the bottom.
        input.click()
        input.typeText("Shorter\r")
        let lastReply = window.staticTexts["Reply to Shorter in session-1"].firstMatch
        XCTAssertTrue(lastReply.waitForExistence(timeout: 5))
        XCTAssertTrue(scrollView.frame.contains(lastReply.frame))
        XCTAssertFalse(scrollView.frame.contains(firstMessage.frame))
    }

    func testChatShowsTheScriptError() {
        launch(withName: "chat_provider")
        popovers.click(rowIndex: 0)

        let window = app.windows["Revise TestInput"]
        XCTAssertTrue(window.waitForExistence(timeout: 5))
        let reply = window.staticTexts.matching(identifier: "chat-reply").element(boundBy: 0)
        waitFor(reply, "value == 'Revised TestInput'", timeout: 5)

        let input = window.textViews["chat-input"]
        input.click()
        input.typeText("fail\r")

        let error = window.staticTexts.matching(NSPredicate(format: "value CONTAINS 'Something broke'")).firstMatch
        XCTAssertTrue(error.waitForExistence(timeout: 5))
    }

    // Poll for the expected clipboard value instead of sleeping a fixed time, then assert it.
    private func assertPasteboard(
        _ expected: String,
        timeout: TimeInterval = 3,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let deadline = Date().addingTimeInterval(timeout)
        while pasteBoard.string(forType: .string) != expected && Date() < deadline {
            RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        }
        XCTAssertEqual(expected, pasteBoard.string(forType: .string), file: file, line: line)
    }

    // Poll every 50 ms. XCTNSPredicateExpectation only re-checks about once a second, which adds up to
    // a second to every wait even when the condition is already true.
    private func waitFor(
        _ element: XCUIElement,
        _ predicate: String,
        timeout: TimeInterval = 3,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        waitUntil(NSPredicate(format: predicate), element, timeout: timeout, file: file, line: line)
    }

    private func waitForRowLabel(
        _ expected: String,
        rowIndex: Int,
        file: StaticString = #filePath,
        line: UInt = #line
    ) {
        let row = popovers.scrollViews.buttons.element(boundBy: rowIndex)
        waitUntil(NSPredicate(format: "label == %@", expected), row, timeout: 3, file: file, line: line)
    }

    private func waitUntil(
        _ predicate: NSPredicate,
        _ element: XCUIElement,
        timeout: TimeInterval,
        file: StaticString,
        line: UInt
    ) {
        let deadline = Date().addingTimeInterval(timeout)
        while !predicate.evaluate(with: element) {
            guard Date() < deadline else {
                XCTFail("Timed out waiting for \(predicate.predicateFormat)", file: file, line: line)
                return
            }
            RunLoop.current.run(until: Date().addingTimeInterval(0.05))
        }
    }

    private func installProvider(_ name: String) {
        let fm = FileManager.default
        let source = Bundle(for: type(of: self)).url(forResource: name, withExtension: "rb")!
        try! fm.createDirectory(
            at: Self.selectedProvider.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try? fm.removeItem(at: Self.selectedProvider)
        try! fm.copyItem(at: source, to: Self.selectedProvider)
    }

    private func launch(withName: String, expectPopover: Bool = true, extraArguments: [String] = []) {
        installProvider(withName)
        app.launchArguments = ["-test", "TestInput"] + extraArguments
        app.launch()
        app.activate()
        if expectPopover {
            // The first launch on a fresh CI machine can take several seconds.
            waitFor(app.popovers.element, "exists == true", timeout: 10)
            // Wait for the provider to finish so the rows (not the loading placeholder) are on screen.
            let loading = app.popovers.staticTexts.matching(NSPredicate(format: "value == %@", "Loading...")).firstMatch
            waitFor(loading, "exists == false", timeout: 5)
        }
    }
}

extension XCUIElementQuery {
    // Each tip row is a SwiftUI Button whose accessibility label is the tip's text.
    private func row(_ rowIndex: Int) -> XCUIElement {
        return scrollViews.buttons.element(boundBy: rowIndex)
    }

    func click(rowIndex: Int = 0) {
        let row = row(rowIndex)
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        row.click()
    }

    func getLabel(rowIndex: Int = 0) -> String {
        let row = row(rowIndex)
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        return row.label
    }

    // A special notice (error, no tips, etc.) is plain text with one call-to-action button below it.
    func getNoticeLabel() -> String {
        let text = staticTexts.element(boundBy: 0)
        XCTAssertTrue(text.waitForExistence(timeout: 3))
        return text.value as? String ?? ""
    }

    func clickNoticeButton() {
        let button = buttons.firstMatch
        XCTAssertTrue(button.waitForExistence(timeout: 3))
        button.click()
    }
}
