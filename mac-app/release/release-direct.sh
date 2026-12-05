#!/bin/sh
#
# Builds the direct-download release: a Developer ID-signed, notarized ProgrammableTooltip.app in a zip, plus
# the appcast.xml that tells installed copies about it. See "Release" in DEVELOP.md.
#
# Usage: release/release-direct.sh
#
# Environment variables:
#   NOTARY_PROFILE   notarytool keychain profile to notarize with (default: tip-notary).
#   SKIP_NOTARIZE=1  Skip notarization. Only for trying the build on this Mac; never publish the result.
#   APTABASE_APP_KEY Analytics key to build with (see DEVELOP.md).

set -eu

cd "$(dirname "$0")/.."

notary_profile="${NOTARY_PROFILE:-tip-notary}"
build_dir="build/direct"
archive="$build_dir/Tip.xcarchive"
export_dir="$build_dir/export"
dist_dir="$build_dir/dist"
app="$export_dir/ProgrammableTooltip.app"

rm -rf "$archive" "$export_dir" "$dist_dir"
mkdir -p "$dist_dir"

echo "==> Archiving"
xcodebuild archive \
  -scheme release-direct \
  -archivePath "$archive" \
  -derivedDataPath "$build_dir/DerivedData" \
  -skipPackagePluginValidation \
  -skipMacroValidation \
  > "$build_dir/archive.log" 2>&1 || { tail -40 "$build_dir/archive.log"; exit 1; }

echo "==> Exporting with Developer ID"
xcodebuild -exportArchive \
  -archivePath "$archive" \
  -exportOptionsPlist release/ExportOptions.plist \
  -exportPath "$export_dir" \
  > "$build_dir/export.log" 2>&1 || { tail -40 "$build_dir/export.log"; exit 1; }

echo "==> Verifying"
release/verify-distribution.sh "$app" direct
codesign --verify --deep --strict "$app"

version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
build=$(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist")
tag="v$version"
zip="$dist_dir/ProgrammableTooltip-$version.zip"

if [ "${SKIP_NOTARIZE:-}" = 1 ]; then
  echo "==> Skipping notarization. Don't publish this build."
else
  echo "==> Notarizing (this takes a few minutes)"
  ditto -c -k --sequesterRsrc --keepParent "$app" "$build_dir/notarize.zip"
  xcrun notarytool submit "$build_dir/notarize.zip" --keychain-profile "$notary_profile" --wait
  rm "$build_dir/notarize.zip"
  xcrun stapler staple "$app"
  spctl --assess --type execute --verbose "$app"
fi

echo "==> Packaging"
# The zip is made after stapling, so it carries the notarization ticket.
ditto -c -k --sequesterRsrc --keepParent "$app" "$zip"

echo "==> Generating the appcast"
# Signs the zip with the EdDSA key in the login keychain. The matching public key is SPARKLE_PUBLIC_ED_KEY in
# the Xcode project.
"$build_dir/DerivedData/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_appcast" \
  --download-url-prefix "https://github.com/tanin47/tip/releases/download/$tag/" \
  --link "https://programmabletooltip.com" \
  -o "$dist_dir/appcast.xml" \
  "$dist_dir"

echo
echo "Built $version ($build):"
ls -1 "$dist_dir"
echo
echo "Publish it with:"
echo "  gh release create $tag mac-app/$zip mac-app/$dist_dir/appcast.xml --title $tag --generate-notes"
