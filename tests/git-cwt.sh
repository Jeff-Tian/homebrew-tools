#!/usr/bin/env bash
set -euo pipefail
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
tool="$root/bin/git-cwt"
sandbox="$(mktemp -d)"
sandbox="$(cd "$sandbox" && pwd -P)"
trap 'rm -rf "$sandbox"' EXIT
export GIT_CONFIG_GLOBAL="$sandbox/global-config"
export GIT_CONFIG_NOSYSTEM=1
fail() { echo "FAIL: $*" >&2; exit 1; }
assert_eq() { [[ "$1" == "$2" ]] || fail "expected '$2', got '$1'"; }

mkdir -p "$sandbox/repo"
cd "$sandbox/repo"
git init -q
git config user.name Tester
git config user.email test@example.com
printf 'initial\n' > file
git add file
git commit -qm initial

git branch feature/switch
git worktree add -q "$sandbox/worktree-feature" feature/switch
cd "$sandbox/worktree-feature"
printf 'feature\n' > feature
git add feature
git commit -qm 'feature switch'
feature_sha="$(git rev-parse HEAD)"

git -C "$sandbox/repo" branch feature/passkey
git -C "$sandbox/repo" worktree add -q "$sandbox/worktree-passkey" feature/passkey
cd "$sandbox/worktree-passkey"
printf 'passkey\n' > passkey
git add passkey
git commit -qm 'feature passkey'

assert_eq "$(bash "$tool" feature/switch)" "$sandbox/worktree-feature"
assert_eq "$(bash "$tool" "${feature_sha:0:7}")" "$sandbox/worktree-feature"
assert_eq "$(bash "$tool" PASSKEY)" "$sandbox/worktree-passkey"
assert_eq "$(bash "$tool" feature/pass)" "$sandbox/worktree-passkey"

if bash "$tool" feature >"$sandbox/out" 2>"$sandbox/err"; then fail "ambiguous fuzzy match unexpectedly succeeded"; fi
grep -q ambiguous "$sandbox/err" || fail "missing ambiguity diagnostic"
grep -q worktree-feature "$sandbox/err" || fail "missing first candidate"
grep -q worktree-passkey "$sandbox/err" || fail "missing second candidate"

git -C "$sandbox/repo" branch feature/spaces
git -C "$sandbox/repo" worktree add -q "$sandbox/worktree with spaces" feature/spaces
assert_eq "$(bash "$tool" feature/spaces)" "$sandbox/worktree with spaces"

# NUL-delimited porcelain must preserve embedded newlines in worktree paths.
git -C "$sandbox/repo" branch feature/newline
newline_path="$sandbox/worktree with
newline"
git -C "$sandbox/repo" worktree add -q "$newline_path" feature/newline
assert_eq "$(bash "$tool" feature/newline)" "$newline_path"

bash "$tool" --list | grep -q worktree-feature
bash "$tool" --help | grep -q 'case-insensitive substring'
echo 'git-cwt checks passed.'
