#!/usr/bin/env bash
# Pre-publish guard invoked by CircleCI before `npm publish`.
#
# Exit codes:
#   0  -> Registry lookup succeeded and package.json version is not yet on npm
#         (proceed with `npm publish`).
#   10 -> Registry lookup succeeded and package.json version is already on npm
#         (skip `npm publish` cleanly instead of failing with HTTP 403).
#   *  -> Unexpected error (manifest parse, auth, DNS, registry outage); CI must
#         fail rather than silently skipping or publishing blindly.
set -euo pipefail

pkgjsonversion="$(node -e "
  const pkg = JSON.parse(require('fs').readFileSync('package.json', 'utf8'));
  if (!pkg.version || typeof pkg.version !== 'string') process.exit(1);
  console.log(pkg.version);
")"
echo "Got package.json version $pkgjsonversion"

# Fetch the full list of published versions. Any network, DNS, auth, or registry
# failure aborts with a non-zero exit code (not 10), failing the CI job loudly.
published_json="$(npm view @pinwheel/react-native-pinwheel versions --json)"

already_published="$(PUBLISHED_JSON="$published_json" TARGET_VERSION="$pkgjsonversion" node -e "
  const parsed = JSON.parse(process.env.PUBLISHED_JSON);
  const versions = Array.isArray(parsed) ? parsed : [parsed];
  console.log(versions.includes(process.env.TARGET_VERSION) ? 'yes' : 'no');
")"

if [[ "$already_published" == "yes" ]]; then
  echo "SKIPPING: @pinwheel/react-native-pinwheel@$pkgjsonversion is already published on npm."
  exit 10
fi

echo "Ready to publish @pinwheel/react-native-pinwheel@$pkgjsonversion."
