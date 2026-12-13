#!/usr/bin/env bash
# bump-version — update Formula and Scoop manifest versions.
#
# Usage:
#   ./scripts/bump-version.sh <tool-name> 0.2.4
#   ./scripts/bump-version.sh <tool-name>        # minor bump: 0.5.3 -> 0.6.0
#
# Updates:
#   1. Formula/<tool>.rb  version "x.y.z"
#   2. Formula/<tool>.rb  revision, set to HEAD, which must already contain the source
#   3. bucket/<tool>.json  .version, when the Scoop manifest exists
#   4. bin/<tool>  hardcoded VERSION="x.y.z", when the script has one

set -euo pipefail

if [ $# -lt 1 ]; then
  echo "Usage: $0 <tool-name> [new-version]" >&2
  echo "  e.g. $0 git-auto-commit 0.2.4" >&2
  exit 1
fi

TOOL="$1"
NEW_VERSION="${2:-}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
JSON="$ROOT/bucket/${TOOL}.json"
FORMULA="$ROOT/Formula/${TOOL}.rb"

if [ ! -f "$FORMULA" ]; then
  echo "✗ Not found: $FORMULA" >&2
  exit 1
fi

if [ -z "$NEW_VERSION" ]; then
  CURRENT="$(sed -nE 's/^  version "([0-9]+)\.([0-9]+)\.[0-9]+"$/\1.\2/p' "$FORMULA")"
  if [ -z "$CURRENT" ]; then
    echo "✗ No x.y.z version in $FORMULA; pass <new-version> explicitly." >&2
    exit 1
  fi
  NEW_VERSION="${CURRENT%%.*}.$(( ${CURRENT#*.} + 1 )).0"
fi

# Update the Scoop manifest for tools that provide one.
if [ -f "$JSON" ]; then
  jq --arg v "$NEW_VERSION" '.version = $v' "$JSON" > "${JSON}.tmp" && mv "${JSON}.tmp" "$JSON"
  echo "✓ Updated $JSON"
fi

# Update formula
sed -i.bak "s/^  version \"[^\"]*\"/  version \"${NEW_VERSION}\"/" "$FORMULA"

# The revision must identify the commit that already holds the source being released.
if grep -q '^      revision: "[0-9a-f]*"' "$FORMULA"; then
  REVISION="$(git -C "$ROOT" rev-parse HEAD)"
  sed -i.bak "s/^      revision: \"[0-9a-f]*\"/      revision: \"${REVISION}\"/" "$FORMULA"
  echo "✓ Set revision to ${REVISION}"
fi

rm -f "${FORMULA}.bak"
echo "✓ Updated $FORMULA"

# Formulas without inreplace install the script as-is, so its VERSION must move too.
BIN="$ROOT/bin/${TOOL}"
if grep -q '^VERSION="[0-9]*\.[0-9]*\.[0-9]*"$' "$BIN" 2>/dev/null; then
  sed -i.bak "s/^VERSION=\"[0-9]*\.[0-9]*\.[0-9]*\"$/VERSION=\"${NEW_VERSION}\"/" "$BIN"
  rm -f "${BIN}.bak"
  echo "✓ Updated $BIN"
fi

echo "✓ Version bumped to $NEW_VERSION"
