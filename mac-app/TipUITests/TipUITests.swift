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
