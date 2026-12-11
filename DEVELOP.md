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
* **Info.plist**: the **Add Sparkle keys to Info.plist** build phase adds `SUPublicEDKey` (from the `SPARKLE_PUBLIC_ED_KEY` build setting, which only `ReleaseDirect` defines), `SUEnableInstallerLauncherService`, and `SUEnableAutomaticChecks`, which turns on automatic update checks from the first launch instead of Sparkle asking on the second. `AppUpdater` also turns them back on at every launch, and Settings has no switch for them, so they can't be turned off.
* **Entitlements**: `ReleaseDirect` uses `Tip/TipDirect.entitlements`, which lets the sandboxed app reach Sparkle's installer.

If you add a build configuration, decide which kind it is and copy all four. `release/verify-distribution.sh <app> <app-store|direct>` checks a built app, and CI runs it on both release builds.

A `ReleaseDirect` build that's only signed to run locally can't start: the hardened runtime refuses to load a framework that isn't signed by the same team. To try the updater, make a signed build with `SKIP_NOTARIZE=1 release/release-direct.sh arm64` (see [Release](#release)).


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

Two more workflows publish releases: one builds the direct download when a GitHub release is published, and one uploads the App Store build to TestFlight when you run it (see [Release](#release)).

When you move to a new Xcode version, update `XCODE_PATH` and `runs-on` in all three workflows.


Release
--------

Bump `CFBundleShortVersionString` and `CFBundleVersion` in `mac-app/Tip/Info.plist` first. Both builds use the same numbers. Sparkle compares `CFBundleVersion`, so it must go up with every release.

### Mac App Store

Push a tag `v<version>` (for example, `v4.0.0`; publishing the GitHub release for the direct download creates it), then run the **Publish to TestFlight** workflow (`.github/workflows/publish-testflight.yml`) from the Actions tab, selecting the tag or typing it in the **tag** field:

```sh
gh workflow run publish-testflight.yml -f tag=v4.0.0
```

The workflow runs `release/release-app-store.sh`, which archives the `release` scheme for Apple silicon and Intel, signs it for the App Store, and packages it as `ProgrammableTooltip.pkg`. The workflow then validates the package and uploads it to App Store Connect. Once Apple has processed it (usually 10 to 30 minutes), the build appears in TestFlight; submit it for review from App Store Connect.

App Store Connect accepts each build number only once per version, so the workflow builds with `<CFBundleVersion>.<run number>.<attempt>` (for example, `400.12.1`) instead of the plain `CFBundleVersion`. The direct download keeps the plain one. The workflow fails if the tag isn't `v` followed by the app's version.

To try it on your Mac without uploading anything, with the certificates below in your keychain:

```sh
cd mac-app
release/release-app-store.sh
```

#### Provisioning profile

The build is signed with the Mac App Store provisioning profile in `mac-app/release/AppStore.provisionprofile`. It isn't secret: it holds no private key, and every App Store build ships a copy of it. Profiles expire after a year. To replace it, make a **Mac App Store Connect** distribution profile for `tanin.tip` with the Mac App Distribution certificate under **Certificates, Identifiers & Profiles > Profiles** on the Apple Developer website, download it, and commit it in place of the old one.

#### Secrets

Besides `NOTARY_APPLE_ID`, `NOTARY_PASSWORD` and `APTABASE_APP_KEY` from the [direct download's secrets](#secrets-1), which it uses to upload and build in the same way, the workflow needs:

| Secret | What it is |
| --- | --- |
| `APP_STORE_CERTIFICATES_P12_BASE64` | The **3rd Party Mac Developer Application** and **3rd Party Mac Developer Installer** certificates (Apple Developer calls them Mac App Distribution and Mac Installer Distribution) with their private keys. Select both in Keychain Access, export them together as one `.p12` file, then `base64 -i certificates.p12 \| gh secret set APP_STORE_CERTIFICATES_P12_BASE64` |
| `APP_STORE_CERTIFICATES_PASSWORD` | The password you chose when exporting the `.p12` file |

### Direct download

Publish a GitHub release tagged `v<version>` (for example, `v4.0.0`):

```sh
gh release create v4.0.0 --title v4.0.0 --generate-notes
```

The **Release** workflow (`.github/workflows/release.yml`) then runs `release/release-direct.sh` once for Apple silicon (`arm64`) and once for Intel (`x64`). Each run archives the `release-direct` scheme for that architecture, signs it with Developer ID, notarizes it, and attaches two files to the release:

* `ProgrammableTooltip-<version>-<arch>.dmg`: a disk image with the app and a link to /Applications. Both the app and the disk image are notarized and stapled
* `appcast-<arch>.xml`: the feed that tells installed copies of that architecture about the new version, with the disk image's EdDSA signature

The workflow fails if the tag isn't `v` followed by the app's version. If a run fails, fix the cause and re-run it from the Actions tab; it replaces the files it already attached.

An installed copy reads `https://github.com/tanin47/tip/releases/latest/download/appcast-<arch>.xml`, so it only sees a release that is the latest one (not a draft or a pre-release) and has the files attached. Between publishing a release and the workflow finishing (about ten minutes), that URL doesn't exist, and **Check for Updates…** shows an error.

#### Secrets

The workflow needs these repository secrets (**Settings > Secrets and variables > Actions**, or `gh secret set <name>`):

| Secret | What it is |
| --- | --- |
| `DEVELOPER_ID_CERTIFICATE_P12_BASE64` | The **Developer ID Application** certificate and its private key. Export it from Keychain Access as a `.p12` file, then `base64 -i certificate.p12 \| gh secret set DEVELOPER_ID_CERTIFICATE_P12_BASE64` |
| `DEVELOPER_ID_CERTIFICATE_PASSWORD` | The password you chose when exporting the `.p12` file |
| `NOTARY_APPLE_ID` | The Apple ID to notarize with |
| `NOTARY_PASSWORD` | An [app-specific password](https://support.apple.com/102654) for that Apple ID |
| `SPARKLE_PRIVATE_KEY` | The private EdDSA key that signs updates. `generate_keys -x key.txt && gh secret set SPARKLE_PRIVATE_KEY < key.txt && rm key.txt` |
| `APTABASE_APP_KEY` | The analytics key (see [Analytics](#analytics)). Optional; without it the release sends no analytics |

The private EdDSA key lives in the login keychain of the Mac that generated it (the item is named "Private key for signing Sparkle updates"), and its public half is `SPARKLE_PUBLIC_ED_KEY` in the Xcode project. **Back it up**: without it, you can't publish an update that installed copies will accept. `generate_keys` is one of Sparkle's tools; after a build, it's in `SourcePackages/artifacts/sparkle/Sparkle/bin` in the derived data folder.

#### Building it on your Mac

To try a release build without publishing anything:

```sh
cd mac-app
SKIP_NOTARIZE=1 release/release-direct.sh arm64
```

It needs the Developer ID Application certificate and the private EdDSA key in your keychain, and writes the files to `mac-app/build/direct-arm64/dist`. Without `SKIP_NOTARIZE=1`, it also notarizes the app, using a keychain profile named `tip-notary` (`xcrun notarytool store-credentials tip-notary --apple-id <your Apple ID> --team-id <your team ID>`).

Debugging
----------

* Update the list of macOS Services after changing them in `Info.plist`: `/System/Library/CoreServices/pbs -update`
* See the list of macOS Services: `/System/Library/CoreServices/pbs -dump`
* See the UI tree in a UI test: `print(app.debugDescription)`, or print `.debugDescription` on any `XCUIElement` or `XCUIElementQuery`
* See the app's logs: open **Show log** from the menu bar icon, or open Console.app and filter by the `tanin.tip` subsystem
