#!/bin/sh
# Called by the debug scheme's Test pre-action ("install") and post-action ("restore").
# Swaps the user's provider.script for the UI test dispatcher and puts it back afterwards.
DIR="$HOME/Library/Application Scripts/tanin.tip"
PROVIDER="$DIR/provider.script"
BACKUP="$DIR/provider.script.uitest-backup"
MARKER="$DIR/.uitest-installed"

case "$1" in
install)
  mkdir -p "$DIR"
  # Only back up a real provider, never a dispatcher left behind by an interrupted run.
  if [ -e "$PROVIDER" ] && [ ! -e "$MARKER" ] && [ ! -e "$BACKUP" ]; then
    mv "$PROVIDER" "$BACKUP"
  fi
  cp "$(dirname "$0")/uitest_provider_dispatcher.sh" "$PROVIDER"
  chmod 755 "$PROVIDER"
  touch "$MARKER"
  ;;
restore)
  if [ -e "$MARKER" ]; then
    rm -f "$PROVIDER" "$MARKER"
    if [ -e "$BACKUP" ]; then
      mv "$BACKUP" "$PROVIDER"
    fi
  fi
  ;;
*)
  echo "usage: $0 install|restore" >&2
  exit 1
  ;;
esac
