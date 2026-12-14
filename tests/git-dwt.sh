#!/usr/bin/env bash
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tool="$root/bin/git-dwt"
sandbox="$(mktemp -d)"
sandbox="$(cd "$sandbox" && pwd -P)"
trap 'rm -rf "$sandbox"' EXIT
export GIT_CONFIG_GLOBAL="$sandbox/global-config"
export GIT_CONFIG_NOSYSTEM=1

fail() { echo "FAIL: $*" >&2; exit 1; }
assert_eq() { [[ "$1" == "$2" ]] || fail "expected '$2', got '$1'"; }
repo="$sandbox/repo"
mkdir -p "$repo"
git -C "$repo" init -q
git -C "$repo" config user.name Tester
git -C "$repo" config user.email test@example.com
echo base > "$repo/file"
git -C "$repo" add file
git -C "$repo" commit -qm base

git -C "$repo" branch feature/remove-me
git -C "$repo" worktree add -q "$sandbox/remove-me" feature/remove-me
assert_eq "$(bash "$tool" --version)" "git-dwt 0.1.0"
bash "$tool" --help >/dev/null
(cd "$repo" && bash "$tool" --list) | grep -q "$sandbox/remove-me"

# Exact branch and unique fuzzy branch-name matching.
git -C "$repo" branch feature/fuzzy-target
git -C "$repo" worktree add -q "$sandbox/fuzzy" feature/fuzzy-target
assert_eq "$(git -C "$sandbox/remove-me" rev-parse --show-toplevel)" "$sandbox/remove-me"
if (cd "$sandbox/remove-me" && bash "$tool" remove-me) >"$sandbox/out" 2>&1; then
  fail "removed the current worktree"
fi
test -d "$sandbox/remove-me" || fail "current worktree was removed"
# Run from the main worktree; the target is clean.
(cd "$repo" && bash "$tool" remove-me)
test ! -e "$sandbox/remove-me" || fail "exact branch target still exists"
(cd "$repo" && bash "$tool" fuzzy)
test ! -e "$sandbox/fuzzy" || fail "fuzzy target still exists"

# Hash-prefix matching, including detached HEAD with a unique commit.
git -C "$repo" branch feature/hash-source
git -C "$repo" worktree add -q "$sandbox/hash-source" feature/hash-source
echo unique > "$sandbox/hash-source/unique"
git -C "$sandbox/hash-source" add unique
git -C "$sandbox/hash-source" commit -qm "unique detached target"
git -C "$repo" worktree remove "$sandbox/hash-source"
git -C "$repo" worktree add -q --detach "$sandbox/detached" feature/hash-source
head="$(git -C "$sandbox/detached" rev-parse HEAD)"
(cd "$repo" && bash "$tool" "${head:0:8}")
test ! -e "$sandbox/detached" || fail "detached target still exists"

# Spaces and newlines in worktree paths.
git -C "$repo" branch feature/spaces
git -C "$repo" worktree add -q "$sandbox/worktree with spaces" feature/spaces
(cd "$repo" && bash "$tool" feature/spaces)
test ! -e "$sandbox/worktree with spaces" || fail "space path still exists"

git -C "$repo" branch feature/newline
newline_path="$sandbox/worktree with
newline"
git -C "$repo" worktree add -q "$newline_path" feature/newline
(cd "$repo" && bash "$tool" feature/newline)
test ! -e "$newline_path" || fail "newline path still exists"

# Dirty worktrees are not deleted unless --force is explicit.
git -C "$repo" branch feature/dirty
git -C "$repo" worktree add -q "$sandbox/dirty" feature/dirty
echo changed > "$sandbox/dirty/file"
if (cd "$repo" && bash "$tool" feature/dirty) >"$sandbox/out" 2>&1; then
  fail "removed dirty worktree without --force"
fi
test -d "$sandbox/dirty" || fail "dirty worktree disappeared"
(cd "$repo" && bash "$tool" --force feature/dirty)
test ! -e "$sandbox/dirty" || fail "--force did not remove dirty worktree"

# Ambiguous substring matches must fail without deleting either candidate.
git -C "$repo" branch feature/ambiguous-one
git -C "$repo" branch feature/ambiguous-two
git -C "$repo" worktree add -q "$sandbox/ambiguous-one" feature/ambiguous-one
git -C "$repo" worktree add -q "$sandbox/ambiguous-two" feature/ambiguous-two
if (cd "$repo" && bash "$tool" ambiguous) >"$sandbox/out" 2>&1; then
  fail "ambiguous query unexpectedly succeeded"
fi
test -d "$sandbox/ambiguous-one" && test -d "$sandbox/ambiguous-two" || fail "ambiguous worktree was deleted"

# Unknown options and queries fail cleanly.
if (cd "$repo" && bash "$tool" --unknown) >"$sandbox/out" 2>&1; then fail "unknown option accepted"; fi
if (cd "$repo" && bash "$tool" does-not-exist) >"$sandbox/out" 2>&1; then fail "unknown target accepted"; fi

echo "git-dwt tests passed."
