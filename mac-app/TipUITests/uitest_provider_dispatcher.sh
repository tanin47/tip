#!/bin/sh
# Installed as provider.script while the UI tests run (see uitest_provider.sh).
# The sandboxed test runner can't write to the app's script folder, so each test drops the provider it wants
# into the runner's own container, and this dispatcher (which runs outside the sandbox) executes it.
SELECTED="$HOME/Library/Containers/tanin.tip.tipUITests.xctrunner/Data/tip-uitest/provider.rb"
if [ ! -f "$SELECTED" ]; then
  echo '[]'
  exit 0
fi
exec /usr/bin/ruby "$SELECTED" "$@"
