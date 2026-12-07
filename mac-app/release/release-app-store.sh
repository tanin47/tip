#!/bin/sh
#
# Builds the Mac App Store package: ProgrammableTooltip.pkg, signed for the App Store and ready to upload to
# App Store Connect (and from there to TestFlight). See "Release" in DEVELOP.md. The Publish to TestFlight
# workflow (.github/workflows/publish-testflight.yml) runs this and uploads the result.
#
# Usage: release/release-app-store.sh
#
# Environment variables:
#   PROVISIONING_PROFILE  Path to the Mac App Store provisioning profile for tanin.tip
#                         (default: release/AppStore.provisionprofile).
#   BUILD_NUMBER          CFBundleVersion to build with (default: the one in Tip/Info.plist). App Store Connect
#                         rejects a build number it has already received for this version.
#   RELEASE_TAG           Tag being released (default: v<app version>). It must be v<app version>.
#   APTABASE_APP_KEY      Analytics key to build with (see DEVELOP.md).
#
# The keychain must hold the "3rd Party Mac Developer Application" and "3rd Party Mac Developer Installer"
# certificates (Apple calls them Mac App Distribution and Mac Installer Distribution) of the team below.

set -eu

cd "$(dirname "$0")/.."

team_id=S6482XAL5E
bundle_id=tanin.tip
build_dir="build/app-store"
archive="$build_dir/Tip.xcarchive"
export_dir="$build_dir/export"
app="$archive/Products/Applications/ProgrammableTooltip.app"
pkg="$export_dir/ProgrammableTooltip.pkg"

profile="${PROVISIONING_PROFILE:-release/AppStore.provisionprofile}"
if [ ! -f "$profile" ]; then
  echo "error: $profile doesn't exist. See \"Mac App Store\" in DEVELOP.md for how to get the profile." >&2
  exit 1
fi

rm -rf "$build_dir"
mkdir -p "$build_dir"

version=$(plutil -extract CFBundleShortVersionString raw Tip/Info.plist)
build="${BUILD_NUMBER:-$(plutil -extract CFBundleVersion raw Tip/Info.plist)}"
tag="${RELEASE_TAG:-v$version}"
if [ "$tag" != "v$version" ]; then
  echo "error: The release tag is $tag, but the app's version is $version. The tag must be v$version." >&2
  exit 1
fi

echo "==> Installing the provisioning profile"
profile_plist="$build_dir/profile.plist"
security cms -D -i "$profile" > "$profile_plist"
profile_uuid=$(plutil -extract UUID raw "$profile_plist")
profile_app_id=$(plutil -extract Entitlements.com\\.apple\\.application-identifier raw "$profile_plist" 2> /dev/null || true)
if [ "$profile_app_id" != "$team_id.$bundle_id" ]; then
  echo "error: The provisioning profile isn't a Mac profile for $team_id.$bundle_id (it's for '$profile_app_id')." >&2
  exit 1
fi
if plutil -extract ProvisionedDevices raw "$profile_plist" > /dev/null 2>&1; then
  echo "error: The provisioning profile is a development profile. Use a Mac App Store one." >&2
  exit 1
fi
profiles_dir="$HOME/Library/Developer/Xcode/UserData/Provisioning Profiles"
mkdir -p "$profiles_dir"
cp "$profile" "$profiles_dir/$profile_uuid.provisionprofile"

# The build number goes into a copy of Info.plist, so building doesn't change the checked-in one.
info_plist="$PWD/$build_dir/Info.plist"
cp Tip/Info.plist "$info_plist"
plutil -replace CFBundleVersion -string "$build" "$info_plist"

echo "==> Archiving $version ($build)"
# The profile isn't set here: as a command-line build setting it would apply to the Swift packages' resource
# bundles too, which can't have one. The export below signs the app with it.
xcodebuild archive \
  -scheme release \
  -destination 'generic/platform=macOS' \
  -archivePath "$archive" \
  -derivedDataPath "$build_dir/DerivedData" \
  -skipPackagePluginValidation \
  -skipMacroValidation \
  INFOPLIST_FILE="$info_plist" \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="3rd Party Mac Developer Application" \
  DEVELOPMENT_TEAM="$team_id" \
  > "$build_dir/archive.log" 2>&1 || { tail -40 "$build_dir/archive.log"; exit 1; }

echo "==> Verifying"
release/verify-distribution.sh "$app" app-store
codesign --verify --deep --strict "$app"

echo "==> Exporting for the App Store"
export_options="$build_dir/ExportOptions.plist"
cat > "$export_options" << EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key>
	<string>app-store-connect</string>
	<key>signingStyle</key>
	<string>manual</string>
	<key>signingCertificate</key>
	<string>3rd Party Mac Developer Application</string>
	<key>installerSigningCertificate</key>
	<string>3rd Party Mac Developer Installer</string>
	<key>teamID</key>
	<string>$team_id</string>
	<key>provisioningProfiles</key>
	<dict>
		<key>$bundle_id</key>
		<string>$profile_uuid</string>
	</dict>
</dict>
</plist>
EOF
xcodebuild -exportArchive \
  -archivePath "$archive" \
  -exportOptionsPlist "$export_options" \
  -exportPath "$export_dir" \
  > "$build_dir/export.log" 2>&1 || { tail -40 "$build_dir/export.log"; exit 1; }

if [ ! -f "$pkg" ]; then
  echo "error: The export didn't produce $pkg." >&2
  ls -la "$export_dir" >&2
  exit 1
fi
pkgutil --check-signature "$pkg"

echo "==> Checking the packaged app"
# The App Store rejects an app without its provisioning profile or the application identifier it grants.
expanded="$build_dir/expanded"
pkgutil --expand-full "$pkg" "$expanded"
packaged_app=$(find "$expanded" -name ProgrammableTooltip.app -type d -prune | head -1)
[ -n "$packaged_app" ] || { echo "error: The package has no ProgrammableTooltip.app." >&2; exit 1; }
release/verify-distribution.sh "$packaged_app" app-store
if [ ! -f "$packaged_app/Contents/embedded.provisionprofile" ]; then
  echo "error: The packaged app has no embedded provisioning profile." >&2
  exit 1
fi
if ! codesign -d --entitlements - --xml "$packaged_app" 2> /dev/null | grep -q "$team_id.$bundle_id"; then
  echo "error: The packaged app isn't signed with the application identifier $team_id.$bundle_id." >&2
  exit 1
fi
built_archs=$(lipo -archs "$packaged_app/Contents/MacOS/ProgrammableTooltip")
echo "Architectures: $built_archs"
case "$built_archs" in
  *arm64*x86_64* | *x86_64*arm64*) ;;
  *)
    echo "error: The app should run on Apple silicon and Intel, but it's built for '$built_archs'." >&2
    exit 1
    ;;
esac

echo
echo "Built $version ($build): $pkg"
