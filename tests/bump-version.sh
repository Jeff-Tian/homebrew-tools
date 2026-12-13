#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
sandbox="$(mktemp -d)"
trap 'rm -rf "$sandbox"' EXIT

mkdir -p "$sandbox/scripts" "$sandbox/Formula" "$sandbox/bucket" "$sandbox/bin"
cp "$repo_root/scripts/bump-version.sh" "$sandbox/scripts/"
printf 'class Demo < Formula\n  url "https://example.test/demo.git",\n      revision: "0000000000000000000000000000000000000000",\n      using: :git\n  version "0.9.7"\nend\n' \
  > "$sandbox/Formula/demo.rb"
printf '{"version": "0.9.7"}\n' > "$sandbox/bucket/demo.json"
printf '#!/usr/bin/env bash\nVERSION="0.9.7"\n' > "$sandbox/bin/demo"

cd "$sandbox"
git init -q
git config user.email test@example.com
git config user.name Test
git add -A
git commit -qm "fixture"
head_sha="$(git rev-parse HEAD)"

"$sandbox/scripts/bump-version.sh" demo >/dev/null
test "$(sed -n 's/^  version "\(.*\)"$/\1/p' "$sandbox/Formula/demo.rb")" = '0.10.0'
test "$(sed -n 's/^      revision: "\(.*\)",$/\1/p' "$sandbox/Formula/demo.rb")" = "$head_sha" \
  || { echo "FAIL: revision not set to HEAD" >&2; exit 1; }
test "$(jq -r .version "$sandbox/bucket/demo.json")" = '0.10.0'
grep -qx 'VERSION="0.10.0"' "$sandbox/bin/demo" || { echo "FAIL: bin VERSION not bumped" >&2; exit 1; }

# A bin script whose version is injected by the formula (inreplace) is left alone.
printf 'class Injected < Formula\n  version "0.4.0"\nend\n' > "$sandbox/Formula/injected.rb"
printf '#!/usr/bin/env bash\nVERSION="${DEMO_VERSION:-}"\n' > "$sandbox/bin/injected"
"$sandbox/scripts/bump-version.sh" injected 0.5.0 >/dev/null
grep -qx '  version "0.5.0"' "$sandbox/Formula/injected.rb"
grep -qx 'VERSION="${DEMO_VERSION:-}"' "$sandbox/bin/injected" \
  || { echo "FAIL: injected VERSION overwritten" >&2; exit 1; }

printf 'bump-version checks passed.\n'
