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


### App Store and direct-download builds

The app ships in two ways, and the build configuration decides which one you get:

| Configuration | Scheme | For | Updates |
| --- | --- | --- | --- |
| `Debug` | `debug` | Development and tests | None |
| `Release` | `release` | The Mac App Store | By the App Store |
| `ReleaseDirect` | `release-direct` | The download on GitHub Releases | By itself, with [Sparkle](https://sparkle-project.org) |

The Mac App Store rejects apps that update themselves, so only `ReleaseDirect` contains Sparkle:

* **Code**: updater code goes inside `#if DIRECT_DISTRIBUTION` (see `Tip/App/AppUpdater.swift`).
* **Framework**: `Debug` and `Release` list Sparkle in `EXCLUDED_SOURCE_FILE_NAMES`, so they neither link nor embed it. `Sparkle.xcframework` there prevents linking, and `Sparkle.framework` prevents embedding; both are needed, or the app crashes at launch.
* **Info.plist**: the **Add Sparkle keys to Info.plist** build phase adds `SUFeedURL`, `SUPublicEDKey` and `SUEnableInstallerLauncherService` from the `SPARKLE_*` build settings, which only `ReleaseDirect` defines.
* **Entitlements**: `ReleaseDirect` uses `Tip/TipDirect.entitlements`, which lets the sandboxed app reach Sparkle's installer.

If you add a build configuration, decide which kind it is and copy all four. `release/verify-distribution.sh <app> <app-store|direct>` checks a built app, and CI runs it on both release builds.

A `ReleaseDirect` build that's only signed to run locally can't start: the hardened runtime refuses to load a framework that isn't signed by the same team. To try the updater, make a signed build with `SKIP_NOTARIZE=1 release/release-direct.sh` (see [Release](#release)).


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
* **App Store and direct builds**: builds the `release` and `release-direct` schemes and checks that only the direct build contains Sparkle.

When you move to a new Xcode version, update `XCODE_PATH` and `runs-on` in the workflow.


Release
--------

Bump `CFBundleShortVersionString` and `CFBundleVersion` in `mac-app/Tip/Info.plist` first. Both builds use the same numbers. Sparkle compares `CFBundleVersion`, so it must go up with every release.

### Mac App Store

Archive the `release` scheme and upload it to App Store Connect.

### Direct download

One-time setup on the Mac that makes releases:

* A **Developer ID Application** certificate for the team in the keychain.
* Credentials for notarization, stored as a keychain profile named `tip-notary`:
  `xcrun notarytool store-credentials tip-notary --apple-id <your Apple ID> --team-id <your team ID>`
* The private EdDSA key that signs updates, in the login keychain (the item is named "Private key for signing Sparkle updates"). Its public half is `SPARKLE_PUBLIC_ED_KEY` in the Xcode project. **Back it up**: without it, you can't publish an update that installed copies will accept. Export it with Sparkle's `generate_keys -x <file>` and import it on another Mac with `generate_keys -f <file>`.

Then:

```sh
cd mac-app
APTABASE_APP_KEY=A-US-1234567890 release/release-direct.sh
```

The script archives the `release-direct` scheme, signs it with Developer ID, notarizes it, and writes two files to `mac-app/build/direct/dist`:

* `ProgrammableTooltip-<version>.zip`: the app
* `appcast.xml`: the feed that tells installed copies about the new version, with the zip's EdDSA signature

Publish both as assets of a GitHub release tagged `v<version>`; the script prints the `gh release create` command. The app reads `https://github.com/tanin47/tip/releases/latest/download/appcast.xml`, so the release must be the latest one (not a draft or a pre-release) and must have `appcast.xml`, or installed copies won't see it.


Debugging
----------

* Update the list of macOS Services after changing them in `Info.plist`: `/System/Library/CoreServices/pbs -update`
* See the list of macOS Services: `/System/Library/CoreServices/pbs -dump`
* See the UI tree in a UI test: `print(app.debugDescription)`, or print `.debugDescription` on any `XCUIElement` or `XCUIElementQuery`
* See the app's logs: open **Show log** from the menu bar icon, or open Console.app and filter by the `tanin.tip` subsystem
