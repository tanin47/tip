#!/bin/sh
#
# Checks that a built app contains Sparkle (the updater) exactly when it should.
#
# The Mac App Store rejects apps that update themselves, so the App Store build must not contain any trace of
# Sparkle. The direct-download build must contain all of it, or it could never update.
#
# Usage: verify-distribution.sh <path to ProgrammableTooltip.app> <app-store|direct>

set -eu

app="$1"
kind="$2"

fail() {
  echo "error: $1" >&2
  exit 1
}

[ -d "$app" ] || fail "$app doesn't exist."

links_sparkle=no
# Debug builds keep the app's code in ProgrammableTooltip.debug.dylib, so check every binary.
for binary in "$app"/Contents/MacOS/*; do
  if otool -L "$binary" | grep -q "Sparkle.framework"; then
    links_sparkle=yes
  fi
done

embeds_sparkle=no
if [ -e "$app/Contents/Frameworks/Sparkle.framework" ]; then
  embeds_sparkle=yes
fi

sparkle_keys=$(plutil -p "$app/Contents/Info.plist" | grep -c '"SU' || true)

entitlements=$(codesign -d --entitlements - --xml "$app" 2>/dev/null || true)
has_exception=no
if echo "$entitlements" | grep -q "temporary-exception"; then
  has_exception=yes
fi

case "$kind" in
  app-store)
    [ "$links_sparkle" = no ] || fail "The App Store build links Sparkle."
    [ "$embeds_sparkle" = no ] || fail "The App Store build embeds Sparkle.framework."
    [ "$sparkle_keys" = 0 ] || fail "The App Store build has Sparkle keys in its Info.plist."
    [ "$has_exception" = no ] || fail "The App Store build has a temporary-exception entitlement."
    ;;
  direct)
    [ "$links_sparkle" = yes ] || fail "The direct build doesn't link Sparkle."
    [ "$embeds_sparkle" = yes ] || fail "The direct build doesn't embed Sparkle.framework."
    for key in SUPublicEDKey SUEnableInstallerLauncherService SUEnableAutomaticChecks; do
      plutil -extract "$key" raw "$app/Contents/Info.plist" > /dev/null 2>&1 \
        || fail "The direct build's Info.plist has no $key."
    done
    # An unsigned build (CODE_SIGNING_ALLOWED=NO) has no entitlements to check.
    if [ -n "$entitlements" ]; then
      [ "$has_exception" = yes ] || fail "The direct build lacks the entitlement that lets it reach Sparkle's installer."
    fi
    ;;
  *)
    fail "Unknown kind '$kind'. Use app-store or direct."
    ;;
esac

echo "OK: $app is a valid $kind build."
