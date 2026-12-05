Develop
========

How to build Programmable Tooltip from source and run its tests.


Requirements
-------------

* macOS 15 or later
* Xcode 27.2 or later (accept the license once with `sudo xcodebuild -license accept`)
* Ruby at `/usr/bin/ruby` (ships with macOS) for the UI tests


Build
------

Open `mac-app/Tip.xcodeproj` in Xcode and run the **debug** scheme. Or build from the command line:

```sh
cd mac-app
xcodebuild -scheme debug -skipPackagePluginValidation -skipMacroValidation build
```

`-skipPackagePluginValidation` is needed because [R.swift](https://github.com/mac-cain13/R.swift) runs as a Swift package build plugin. In Xcode, approve the plugin the first time it asks.

### Analytics

The app sends anonymous usage events to [Aptabase](https://aptabase.com) only when it's built with an Aptabase app key. Without one, analytics are off and nothing is sent. To build with a key, set the `APTABASE_APP_KEY` environment variable:

```sh
APTABASE_APP_KEY=A-US-1234567890 xcodebuild -scheme debug -skipPackagePluginValidation -skipMacroValidation build
```

The key ends up in the app's `Info.plist` as `AptabaseAppKey`. Xcode only sees the variable when it's started from a shell where the variable is set; when building from the Xcode app, either launch Xcode that way, or pass the value as a build setting instead (`xcodebuild APTABASE_APP_KEY=A-US-1234567890 ...`).

### Code signing

The project is set up with the maintainer's Apple team (`DEVELOPMENT_TEAM`). To build and run it yourself, either:

* select your own team under **Signing & Capabilities** for the `Tip` target (don't commit that change), or
* build without signing: add `CODE_SIGNING_ALLOWED=NO` to the `xcodebuild` command above.


Test
-----

```sh
cd mac-app
xcodebuild -scheme debug -skipPackagePluginValidation -skipMacroValidation test
```

The UI tests launch the app and drive it on screen, so don't use the mouse or keyboard while they run.

**Your provider script is swapped out while the tests run.** The app only runs `~/Library/Application Scripts/tanin.tip/provider.script`, and the sandboxed test runner can't write there. So the **debug** scheme's Test pre-action (`mac-app/TipUITests/uitest_provider.sh install`):

1. moves your `provider.script` to `provider.script.uitest-backup`, and
2. installs `uitest_provider_dispatcher.sh` as `provider.script`.

Each test copies its own provider (`mac-app/TipUITests/*.rb`) into the test runner's container, and the dispatcher runs it. The Test post-action (`uitest_provider.sh restore`) puts your script back. If a run is interrupted, run this to restore it:

```sh
mac-app/TipUITests/uitest_provider.sh restore
```

The first time you run the tests from Xcode, macOS may ask whether Xcode can access data from other apps. Allow it, or the pre-action can't install the dispatcher and every test will show "No Tips".


Format and lint
----------------

The project uses Apple's [swift-format](https://github.com/swiftlang/swift-format), which ships with Xcode. Its configuration is `.swiftformat`. From the repository root:

```sh
# Fix formatting
xcrun swift-format format --configuration .swiftformat --recursive --in-place mac-app

# Check for lint errors (CI fails on any)
xcrun swift-format lint --configuration .swiftformat --recursive --strict mac-app
```


Continuous integration
-----------------------

GitHub Actions (`.github/workflows/ci.yml`) runs on every pull request and every push to `main`:

* **Build and test**: builds the app and runs the UI tests on GitHub's `xcode-27` macOS runner with Xcode 27.2. A failed test is retried once. If the job fails, download the `TestResults` artifact and open it in Xcode to see what happened.
* **Format and lint**: runs the two swift-format commands above and fails if the code has lint errors or isn't formatted.

When you move to a new Xcode version, update `XCODE_PATH` and `runs-on` in the workflow.


Debugging
----------

* Update the list of macOS Services after changing them in `Info.plist`: `/System/Library/CoreServices/pbs -update`
* See the list of macOS Services: `/System/Library/CoreServices/pbs -dump`
* See the UI tree in a UI test: `print(app.debugDescription)`, or print `.debugDescription` on any `XCUIElement` or `XCUIElementQuery`
* See the app's logs: open **Show log** from the menu bar icon, or open Console.app and filter by the `tanin.tip` subsystem
