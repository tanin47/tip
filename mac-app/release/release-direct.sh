#!/bin/sh
#
# Builds the direct-download release for one architecture: a Developer ID-signed, notarized
# ProgrammableTooltip.app in a zip, plus the appcast that tells installed copies of that architecture about it.
# See "Release" in DEVELOP.md. The Release workflow (.github/workflows/release.yml) runs this for each
# architecture when a GitHub release is published.
#
# Usage: release/release-direct.sh <arm64|x64>
#
# Environment variables:
#   RELEASE_TAG         Tag of the GitHub release the files will be attached to (default: v<app version>).
#                       It must be v<app version>.
#   SKIP_NOTARIZE=1     Skip notarization. Only for trying the build on this Mac; never publish the result.
#   NOTARY_PROFILE      notarytool keychain profile to notarize with (default: tip-notary).
#   NOTARY_APPLE_ID, NOTARY_PASSWORD
#                       Notarize with this Apple ID and app-specific password instead of a keychain profile.
#   SPARKLE_ED_KEY_FILE File with the private EdDSA key that signs the update (default: the key in the login
#                       keychain).
#   APTABASE_APP_KEY    Analytics key to build with (see DEVELOP.md).

set -eu

case "${1:-}" in
  arm64) xcode_arch=arm64 ;;
  x64) xcode_arch=x86_64 ;;
  *)
    echo "Usage: $0 <arm64|x64>" >&2
    exit 1
    ;;
esac
arch="$1"

cd "$(dirname "$0")/.."

team_id=S6482XAL5E
build_dir="build/direct-$arch"
archive="$build_dir/Tip.xcarchive"
export_dir="$build_dir/export"
dist_dir="$build_dir/dist"
app="$export_dir/ProgrammableTooltip.app"

rm -rf "$archive" "$export_dir" "$dist_dir"
mkdir -p "$dist_dir"

# Signing with Developer ID from the start (instead of Xcode's automatic signing) needs only the certificate
# in a keychain, not an Apple account in Xcode, so it also works on CI.
echo "==> Archiving for $arch"
xcodebuild archive \
  -scheme release-direct \
  -destination 'generic/platform=macOS' \
  -archivePath "$archive" \
  -derivedDataPath "$build_dir/DerivedData" \
  -skipPackagePluginValidation \
  -skipMacroValidation \
  ARCHS="$xcode_arch" \
  ONLY_ACTIVE_ARCH=NO \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="Developer ID Application" \
  DEVELOPMENT_TEAM="$team_id" \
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

built_archs=$(lipo -archs "$app/Contents/MacOS/ProgrammableTooltip")
if [ "$built_archs" != "$xcode_arch" ]; then
  echo "error: The app was built for '$built_archs', not '$xcode_arch'." >&2
  exit 1
fi

version=$(plutil -extract CFBundleShortVersionString raw "$app/Contents/Info.plist")
build=$(plutil -extract CFBundleVersion raw "$app/Contents/Info.plist")
tag="${RELEASE_TAG:-v$version}"
if [ "$tag" != "v$version" ]; then
  echo "error: The release tag is $tag, but the app's version is $version. The tag must be v$version." >&2
  exit 1
fi
zip="$dist_dir/ProgrammableTooltip-$version-$arch.zip"

if [ "${SKIP_NOTARIZE:-}" = 1 ]; then
  echo "==> Skipping notarization. Don't publish this build."
else
  echo "==> Notarizing (this takes a few minutes)"
  ditto -c -k --sequesterRsrc --keepParent "$app" "$build_dir/notarize.zip"
  if [ -n "${NOTARY_APPLE_ID:-}" ]; then
    xcrun notarytool submit "$build_dir/notarize.zip" \
      --apple-id "$NOTARY_APPLE_ID" --team-id "$team_id" --password "$NOTARY_PASSWORD" --wait
  else
    xcrun notarytool submit "$build_dir/notarize.zip" --keychain-profile "${NOTARY_PROFILE:-tip-notary}" --wait
  fi
  rm "$build_dir/notarize.zip"
  xcrun stapler staple "$app"
  spctl --assess --type execute --verbose "$app"
fi

echo "==> Packaging"
# The zip is made after stapling, so it carries the notarization ticket.
ditto -c -k --sequesterRsrc --keepParent "$app" "$zip"

echo "==> Generating the appcast"
# Signs the zip with the private EdDSA key. The matching public key is SPARKLE_PUBLIC_ED_KEY in the Xcode
# project. The appcast's name must match the one in AppUpdater.swift.
if [ -n "${SPARKLE_ED_KEY_FILE:-}" ]; then
  set -- --ed-key-file "$SPARKLE_ED_KEY_FILE"
else
  set --
fi
"$build_dir/DerivedData/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_appcast" \
  "$@" \
  --download-url-prefix "https://github.com/tanin47/tip/releases/download/$tag/" \
  --link "https://programmabletooltip.com" \
  -o "$dist_dir/appcast-$arch.xml" \
  "$dist_dir"

if ! grep -q "sparkle:edSignature" "$dist_dir/appcast-$arch.xml"; then
  echo "error: The appcast has no EdDSA signature. Installed copies would reject this update." >&2
  exit 1
fi

echo
echo "Built $version ($build) for $arch:"
ls -1 "$dist_dir"
