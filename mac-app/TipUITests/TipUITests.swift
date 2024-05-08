import XCTest

final class TipUITests: XCTestCase {

    let pasteBoard = NSPasteboard.general
    let app = XCUIApplication()

    lazy var popovers: XCUIElementQuery = {
        return app.popovers
    }()

    override func setUp() {
        pasteBoard.clearContents()
        pasteBoard.setString("", forType: .string)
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
        XCTAssertEqual("Return TestInput", pasteBoard.string(forType: .string))
    }

    func testFirstRowIsSelectedAsDefault() {
        launch(withName: "good_provider")
        XCTAssertEqual("Return TestInput", popovers.getLabel(rowIndex: 0))
        app.typeKey(XCUIKeyboardKey.`return`, modifierFlags: XCUIElement.KeyModifierFlags.init())
        XCTAssertEqual("Return TestInput", pasteBoard.string(forType: .string))
    }

    func testGoodProviderClickingOnTextWithLabel() {
        launch(withName: "good_provider")
        XCTAssertEqual("{\n  \"input\": \"TestInput\",\n  \"other\": true\n}", popovers.getLabel(rowIndex: 1))
        popovers.click(rowIndex: 1)
        XCTAssertEqual("Value TestInput", pasteBoard.string(forType: .string))
    }

    func testGoodProviderClickingOnURL() {
        launch(withName: "good_provider")
        XCTAssertEqual("Go to TestInput", popovers.getLabel(rowIndex: 2))
        popovers.click(rowIndex: 2)
        XCTAssertEqual("tanintip://TestInput", pasteBoard.string(forType: .string))
    }

    func testGoodProviderClickingOnExecute() {
        launch(withName: "good_provider")

        XCTAssertEqual("Execute TestInput", popovers.getLabel(rowIndex: 3))
        popovers.click(rowIndex: 3)

        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual("Reexecute --execute test test2", popovers.getLabel(rowIndex: 1))
        popovers.click(rowIndex: 1)

        Thread.sleep(forTimeInterval: 1)

        XCTAssertEqual("Result --execute reexecute", popovers.getLabel(rowIndex: 0))
        popovers.click(rowIndex: 0)
        XCTAssertEqual("Result --execute reexecute", pasteBoard.string(forType: .string))
    }

    func testGoodProviderClickingOnExecuteEmpty() {
        launch(withName: "execute_empty_provider")

        XCTAssertEqual("Execute TestInput", popovers.getLabel(rowIndex: 0))
        popovers.click(rowIndex: 0)

        Thread.sleep(forTimeInterval: 1)
        XCTAssertEqual("from_execute:--execute_testempty", pasteBoard.string(forType: .string))

        XCTAssertEqual(
            XCTWaiter.wait(
                for: [XCTKVOExpectation(keyPath: "exists", object: app.popovers.element, expectedValue: false)],
                timeout: 1
            ),
            .completed
        )
    }

    func testProviderAutoExecuteOnText() {
        launch(withName: "auto_execute_text_provider")
        usleep(useconds_t(1000 * 1000))
        XCTAssertEqual("Return Auto TestInput", pasteBoard.string(forType: .string))
    }

    func testProviderAutoExecuteOnUrl() {
        launch(withName: "auto_execute_url_provider", expectPopover: false)
        usleep(useconds_t(200 * 1000))
        XCTAssertEqual("tanintip://auto-TestInput", pasteBoard.string(forType: .string))
    }

    func testNoProvider() {
        app.launchArguments = ["-test", "TestInput", "-provider", "/tmp/something-doesn-exist.rb"]
        app.launch()
        XCTAssertEqual(
            "/tmp/something-doesn-exist.rb doesn't exist. Please make a provider script. Click to see instruction.",
            popovers.getLabel(rowIndex: 0)
        )

        popovers.click(rowIndex: 0)
        usleep(useconds_t(200 * 1000))
        XCTAssertEqual("OpenProviderInstruction", pasteBoard.string(forType: .string))
    }

    func testNoTip() {
        launch(withName: "empty_provider")
        XCTAssertEqual(
            "No tips. You can add tips through your provider script. Click to see the instruction.",
            popovers.getLabel(rowIndex: 0)
        )

        popovers.click(rowIndex: 0)
        usleep(useconds_t(200 * 1000))
        XCTAssertEqual("OpenProviderInstruction", pasteBoard.string(forType: .string))
    }

    func testProviderUnexecutable() {
        launch(withName: "unexecutable_provider")
        let value = popovers.getLabel()
        var message: String = ""
        if let range = value.range(of: "/", options: .backwards) {
            message = String(value[range.lowerBound...])
        }

        XCTAssertEqual(
            "/unexecutable_provider.rb isn't executable. Please chmod 755.",
            message
        )

        popovers.click()
        usleep(useconds_t(200 * 1000))
        XCTAssertEqual("None", pasteBoard.string(forType: .string))
    }

    func testProvideMalformedJson() {
        launch(withName: "malformed_json_provider")
        XCTAssertEqual(
            "Malformed JSON returned from provider. Click to see logs in Console. You'll need to set the filter Process=Tip.",
            popovers.getLabel()
        )
        popovers.click()
        usleep(useconds_t(200 * 1000))
        XCTAssertEqual("OpenConsole", pasteBoard.string(forType: .string))
    }

    func testErrorProvider() {
        launch(withName: "error_provider")
        XCTAssertEqual(
            "Error occurred. Click to see logs in Console. You'll need to set the filter Process=Tip.",
            popovers.getLabel()
        )

        popovers.click()
        usleep(useconds_t(200 * 1000))
        XCTAssertEqual("OpenConsole", pasteBoard.string(forType: .string))
    }

    private func launch(withName: String, expectPopover: Bool = true) {
        let file = Bundle(for: type(of: self)).path(forResource: withName, ofType: "rb")
        app.launchArguments = ["-test", "TestInput", "-provider", file!]
        app.launch()
        app.activate()
        if expectPopover {
            XCTAssertEqual(
                XCTWaiter.wait(
                    for: [XCTKVOExpectation(keyPath: "exists", object: app.popovers.element, expectedValue: true)],
                    timeout: 3
                ),
                .completed
            )
        }
    }

}

extension XCUIElementQuery {
    func click(rowIndex: Int = 0) {
        let row = staticTexts.element(boundBy: rowIndex)
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        row.tap()
    }

    func getLabel(rowIndex: Int = 0) -> String {
        let row = staticTexts.element(boundBy: rowIndex)
        XCTAssertTrue(row.waitForExistence(timeout: 3))
        return row.value as! String
    }
}
