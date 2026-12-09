#!/usr/bin/env bash
# Vendors a pinned PinwheelSDK.xcframework into this wrapper repo so CocoaPods
# installs no longer depend on CocoaPods trunk (read-only since Dec 2, 2026).
# Also writes ios/Frameworks/pinwheel-ios-sdk.lock, which scripts/check-ios-sdk.sh
# verifies in CI.
#
# Usage:
#   scripts/sync-ios-sdk.sh <tag>                              # Sync an immutable pinwheel-ios-sdk release tag (e.g. 4.1.1)
#   scripts/sync-ios-sdk.sh <path/to/PinwheelSDK.xcframework>  # Local dress-rehearsal build (intentionally fails CI if committed)
set -euo pipefail

ARG="${1:?usage: sync-ios-sdk.sh <tag|local-xcframework-path>}"
# Resolve local directory paths against the caller's cwd before changing to repo root.
LOCAL_SRC=""
if [[ -d "$ARG" ]]; then
  LOCAL_SRC="$(cd "$ARG" && pwd -P)"
fi

cd "$(dirname "${BASH_SOURCE[0]}")/.."
DEST_DIR="ios/Frameworks"
REPO_URL="https://github.com/underdog-tech/pinwheel-ios-sdk.git"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# Local path mode: validates and stages an unreleased local xcframework into TMP
# before replacing DEST_DIR, so passing the existing destination or an invalid
# directory can never delete the current binary. Writes tag=local / tree=local
# so check-ios-sdk.sh blocks accidental commits.
if [[ -n "$LOCAL_SRC" ]]; then
  if [[ ! -f "$LOCAL_SRC/Info.plist" ]]; then
    echo "ERROR: $LOCAL_SRC does not look like an XCFramework (missing Info.plist)." >&2
    exit 1
  fi
  cp -R "$LOCAL_SRC" "$TMP/PinwheelSDK.xcframework"
  mkdir -p "$DEST_DIR"
  rm -rf "$DEST_DIR/PinwheelSDK.xcframework"
  mv "$TMP/PinwheelSDK.xcframework" "$DEST_DIR/PinwheelSDK.xcframework"
  printf 'tag=local\ntree=local\n' > "$DEST_DIR/pinwheel-ios-sdk.lock"
  echo "Vendored local PinwheelSDK from $LOCAL_SRC (uncommittable dress-rehearsal build)"
  exit 0
fi

# Confirm the argument is an immutable upstream git tag (rejects branch names
# like master). GIT_TERMINAL_PROMPT=0 fails fast instead of hanging in CI.
GIT_TERMINAL_PROMPT=0 git ls-remote --exit-code --tags "$REPO_URL" "refs/tags/$ARG" >/dev/null

# Shallow-clone only the requested tag and record the git tree hash of
# PinwheelSDK.xcframework (covers all file contents and executable modes).
GIT_TERMINAL_PROMPT=0 git clone --quiet --depth 1 --branch "$ARG" \
  "$REPO_URL" "$TMP/ios-sdk"
TREE="$(git -C "$TMP/ios-sdk" rev-parse HEAD:PinwheelSDK.xcframework)"

# Stage a clean copy first, then replace DEST_DIR so stale files never linger
# and file modes are preserved (matching the upstream git tree hash).
cp -R "$TMP/ios-sdk/PinwheelSDK.xcframework" "$TMP/PinwheelSDK.xcframework"
mkdir -p "$DEST_DIR"
rm -rf "$DEST_DIR/PinwheelSDK.xcframework"
mv "$TMP/PinwheelSDK.xcframework" "$DEST_DIR/PinwheelSDK.xcframework"
printf 'tag=%s\ntree=%s\n' "$ARG" "$TREE" > "$DEST_DIR/pinwheel-ios-sdk.lock"
echo "Vendored PinwheelSDK $ARG (tree $TREE)"
