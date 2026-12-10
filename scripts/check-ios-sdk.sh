#!/usr/bin/env bash
# Verifies that the vendored PinwheelSDK.xcframework matches pinwheel-ios-sdk.lock and upstream tag.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
DEST_DIR="ios/Frameworks"
LOCK_FILE="$DEST_DIR/pinwheel-ios-sdk.lock"
REPO_URL="https://github.com/underdog-tech/pinwheel-ios-sdk.git"

if [[ ! -f "$LOCK_FILE" ]]; then
  echo "ERROR: Missing lock file at $LOCK_FILE" >&2
  exit 1
fi

TAG="$(sed -n 's/^tag=//p' "$LOCK_FILE" | head -n 1)"
TREE="$(sed -n 's/^tree=//p' "$LOCK_FILE" | head -n 1)"

if [[ -z "$TAG" || -z "$TREE" || "$TAG" == "local" || "$TREE" == "local" ]]; then
  echo "ERROR: Invalid or local-only lock file ($LOCK_FILE): tag='$TAG' tree='$TREE'" >&2
  exit 1
fi

# 1. Working tree under DEST_DIR must be clean so local edits cannot mask a mismatch.
if [[ -n "$(git status --porcelain -- "$DEST_DIR")" ]]; then
  echo "ERROR: Uncommitted changes under $DEST_DIR. Commit the synced xcframework and lock file first." >&2
  git status --short -- "$DEST_DIR" >&2
  exit 1
fi

# 2. Committed tree hash in this repo must match the lock file.
COMMITTED_TREE="$(git rev-parse "HEAD:$DEST_DIR/PinwheelSDK.xcframework")"
if [[ "$COMMITTED_TREE" != "$TREE" ]]; then
  echo "ERROR: Committed $DEST_DIR/PinwheelSDK.xcframework ($COMMITTED_TREE) does not match lock ($TREE)." >&2
  exit 1
fi

# 3. Verify the tag exists upstream and its PinwheelSDK.xcframework tree hash matches.
GIT_TERMINAL_PROMPT=0 git ls-remote --exit-code --tags "$REPO_URL" "refs/tags/$TAG" >/dev/null
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

GIT_TERMINAL_PROMPT=0 git clone --quiet --depth 1 --filter=blob:none --no-checkout --branch "$TAG" \
  "$REPO_URL" "$TMP/ios-sdk"
UPSTREAM_TREE="$(git -C "$TMP/ios-sdk" rev-parse HEAD:PinwheelSDK.xcframework)"

if [[ "$UPSTREAM_TREE" != "$TREE" ]]; then
  echo "ERROR: Upstream pinwheel-ios-sdk tag $TAG ($UPSTREAM_TREE) does not match lock ($TREE)." >&2
  exit 1
fi

echo ">> Vendored PinwheelSDK $TAG verified ($TREE)."
