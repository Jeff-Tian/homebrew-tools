# homebrew-tools

Personal Homebrew tap for small developer-workflow tools.

## Install the tap

```sh
brew tap jeff-tian/tools https://github.com/Jeff-Tian/homebrew-tools
```

Since the repo is published as `Jeff-Tian/homebrew-tools` on GitHub, the short
form also works:

```sh
brew tap jeff-tian/tools
```

## Install the Brickverse font

This tap also ships a [Homebrew Cask](https://docs.brew.sh/Cask-Cookbook)
for the [Brickverse](https://font.brickverse.net/) font family (OFL 1.1
licensed). It installs all eight static TTFs (Regular, Italic, Medium,
MediumItalic, SemiBold, SemiBoldItalic, Bold, BoldItalic) into your user
fonts directory.

```sh
brew install --cask jeff-tian/tools/font-brickverse
```

Or, once the tap is installed, the short form works too:

```sh
brew install --cask font-brickverse
```

The cask uses `version :latest` because the download URL always points at
the newest build. Run the following any time you want the latest fonts:

```sh
brew upgrade --cask font-brickverse
```

## Install on Windows

Even made it a private repository, use an authenticated clone and run the installer works.
It copies the tool scripts and Windows command wrappers into a user-level bin
directory and updates your user `PATH`; no manual copying is required.

```powershell
# Authenticate once if needed:
gh auth login

# Clone or update the private repository:
$repo = Join-Path $env:LOCALAPPDATA 'JeffTian\homebrew-tools'
if (Test-Path $repo) {
   git -C $repo pull --ff-only
} else {
   gh repo clone Jeff-Tian/homebrew-tools $repo
}

# Install dependencies through Scoop if missing, then install the tools:
& "$repo\install.ps1" -InstallDependencies
```

If the repository is made public, it can also be installed as a Scoop
bucket:

```powershell
scoop bucket add jeff-tian-tools https://github.com/Jeff-Tian/homebrew-tools
scoop install git-auto-commit git-dco git-cwt
```

If `scoop bucket add` rewrites the URL through an old mirror or proxy such as
`scoop.201704.xyz`, clear the Scoop proxy first with `scoop config rm proxy`.
For a private repository, prefer the authenticated clone installer above;
Scoop's bucket and raw-file downloads are not a good fit for private GitHub
repositories without extra credential plumbing.

After installation, use the tools from PowerShell, Command Prompt, or Git Bash:

```powershell
git auto-commit --version
git dco --version
git dco init
```

`git-auto-commit` supports two AI backends:

- **copilot** (default) — GitHub Copilot CLI. Install it and run `copilot login` once.
- **brickverse** — [Brickverse](https://pub.brickverse.net) model-proxy (Cloudflare Workers AI).
  First run opens a browser for Cloudflare Access login and caches the cookie at
  `$XDG_CACHE_HOME/brickverse/cf_authorization` when `XDG_CACHE_HOME` is non-empty, or
  `~/.cache/brickverse/cf_authorization` otherwise. Requires Ruby. Significantly faster than Copilot CLI
  (~2-5s vs ~25-45s per call).

## Tools

### `git-auto-commit`

Generate a Conventional / Angular-style commit message from the staged diff
using GitHub Copilot CLI, then commit. Inspired by the `auto-releasenotes`
target in [`SimpleMultiApp`](https://github.com/Jeff-Tian/SimpleMultiApp).

```sh
brew install jeff-tian/tools/git-auto-commit

cd ~/some/repo
git add -p                       # stage what you want
git auto-commit                  # AI drafts the message, then asks y/n/edit

# Or in one shot:
git auto-commit -a -y            # stage tracked changes + commit without prompt

# Hint the model:
git auto-commit --type=fix --scope=auth
git auto-commit --scope="auth, ui"          # multiple extra scopes
git auto-commit --ticket=ABC-123            # force a specific ticket id
git auto-commit --no-ticket                 # opt out of ticket auto-prepend
git auto-commit --no-sign-off               # opt out of DCO Signed-off-by trailer
git auto-commit --no-gitmoji                # opt out of gitmoji emoji prefix

# Switch AI backend:
git auto-commit --backend=brickverse        # use Cloudflare Workers AI (fast)
git auto-commit --backend=copilot           # use GitHub Copilot CLI (default)

# Preview only:
git auto-commit --dry-run
git auto-commit --print          # message to stdout (CI-friendly)

# A hook rejected the commit? The message is kept in .git/AUTO_COMMIT_MSG:
git auto-commit --reuse          # retry without calling the AI again
```

Requirements depend on the backend:

- `copilot` backend: `git` + [GitHub Copilot CLI](https://docs.github.com/en/copilot/how-tos/copilot-cli/set-up-copilot-cli/install-copilot-cli). Authenticate once with `copilot login`.
- `brickverse` backend: `git` + `ruby` (preinstalled on macOS). First run opens a browser to complete Cloudflare Access login.

The model output language follows your recent commit history (中文 commits → 中文 message).

#### Scope & ticket auto-detection

The subject is `<emoji> <type>(<scope>): <subject>` where `<scope>` is a comma-space
separated list. A ticket id matching `[A-Z][A-Z0-9]+-[0-9]+` (e.g. `ABC-123`)
or a GitHub issue reference matching `#[0-9]+` (e.g. `#1988`)
is detected from, in priority order:

1. `--ticket=…` flag
2. The current branch name — `feature/ABC-123-some-desc` → `ABC-123`
3. Recent commit messages

The ticket becomes the first item in the scope, followed by any `--scope=`
extras and 1-2 scopes the model infers from the diff. Example:

```
✨ feat(ABC-123, auth, ui): add OAuth login screen
```

Pass `--no-ticket` to disable, or set `GIT_AUTO_COMMIT_TICKET_PATTERN` to a
custom regex (e.g. for `JIRA_1234`-style ids). GitHub issue references are
supported by default, producing subjects such as `fix(#1988, cli): handle errors`.

#### Gitmoji

By default `git auto-commit` prepends a [gitmoji](https://github.com/carloscuesta/gitmoji)
emoji to the commit message, chosen by the commit type:

```
✨ feat(auth): add OAuth login
🐛 fix(api): handle null response
📝 docs(readme): update install guide
```

The emoji mapping is bundled with the tool (in `bin/gitmojis.txt`).
Installations receive the bundled mapping; pass `--no-gitmoji` to disable
the emoji prefix and get plain Conventional Commits:

```
feat(auth): add OAuth login
```

To refresh the gitmoji mapping manually (e.g. after upstream adds new emojis):

```sh
./scripts/update-gitmoji.sh
```

The script fetches the latest data from
[`carloscuesta/gitmoji`](https://raw.githubusercontent.com/carloscuesta/gitmoji/master/packages/gitmojis/src/gitmojis.json)
and regenerates `bin/gitmojis.txt`.

#### DCO sign-off

By default `git auto-commit` runs `git commit -s`, appending a
`Signed-off-by: Your Name <you@example.com>` trailer so the GitHub DCO check
passes. This is idempotent and safe to combine with the [`git dco`](#git-dco)
hook — git won't add a duplicate trailer. Pass `--no-sign-off` to opt out.

Environment overrides:

| Variable | Default | Purpose |
|---|---|---|
| `GIT_AUTO_COMMIT_TICKET_PATTERN` | `([A-Z][A-Z0-9]+-[0-9]+\|#[0-9]+)` | Regex for ticket id detection |
| `GIT_AUTO_COMMIT_BACKEND` | `copilot` | AI backend: `copilot` (Copilot CLI) or `brickverse` (Cloudflare Workers AI) |
| `AI_MODEL` | `auto` (copilot)<br>`llama-3.3-70b` (brickverse) | Model name for `git auto-commit`; `--model` takes precedence. |
| `GIT_AUTO_COMMIT_MAX_DIFF` | `12000` | Truncate the staged diff at N chars before sending. |
| `BRICKVERSE_HOST` | `https://pub.brickverse.net` | (brickverse backend only) Override the model-proxy origin |


### `git-cwt`

Find an existing worktree by branch name, commit hash, or a fuzzy branch-name
match. Exact matches take priority; ambiguous fuzzy matches list all
candidates and fail rather than choosing an arbitrary directory.

```sh
# Print the matching worktree path
git cwt feature/switch
git cwt 374ac8a
git cwt passkey

# List worktrees
git cwt --list
```

Git external subcommands run in a child process and cannot change the parent
shell's working directory. To jump there, add this function to `~/.zshrc`
(or your shell's equivalent):

```sh
cwt() {
  local target
  target="$(command git cwt "$@")" || return $?
  if [[ -d "$target" ]]; then
    cd -- "$target"
  else
    printf 'cwt: invalid worktree path: %s\n' "$target" >&2
    return 1
  fi
}
```

Then use `cwt feature/switch`, `cwt 374ac8a`, or `cwt passkey` to change
the current shell directory. Matching order is exact branch, exact HEAD,
branch prefix, abbreviated HEAD hash (4+ hexadecimal characters), then
case-insensitive branch-name substring. If a fuzzy query matches multiple
worktrees, the command prints candidates and exits with an error.

### `git-dco`

One-shot DCO sign-off hook installer. Adds a `prepare-commit-msg` hook that
appends `Signed-off-by:` to every commit so GitHub's DCO check passes without
having to remember `git commit -s`.

```sh
brew install jeff-tian/tools/git-dco

# Per-repo install (recommended)
cd ~/some/repo
git dco init

# Or install globally for all your repos
git dco init --global

# Diagnose
git dco check

# Remove per-repo
git dco uninstall
```

#### What `git dco init` does

1. Wraps `prepare-commit-msg` in the active hooks directory, preserving any
   existing hook in a sibling `.git-dco-original` file and running it first.
2. Leaves `core.hooksPath` and all other hooks unchanged. With no configuration,
   Git's own hooks directory is used; existing `.githooks` installs keep working.
3. From now on, every `git commit` in this repo auto-appends a `Signed-off-by`
   trailer matching `user.email` (DCO requires the trailer email to match the
   commit author email).

Installation is idempotent, including upgrades from the unmodified 0.1.0 hook.
Uninstall restores the original hook without unsetting `core.hooksPath`; it
refuses to overwrite later edits. Per-repo installation refuses inherited
global/system hooks paths to avoid affecting other repositories.
`init --global` explicitly installs globally, preserving an existing absolute
global hooks path (or choosing `~/.githooks` if unset).

#### Local development / testing the formula

```sh
brew install --HEAD --build-from-source ./Formula/git-dco.rb
# or, after tapping a local path:
brew tap jeff-tian/tools "$(pwd)"
brew install --HEAD jeff-tian/tools/git-dco
```

### `git-agent-guard`

One-shot installer that blocks agent-initiated commits and pushes without
disabling existing formatting, DCO or other Git hooks.

```sh
brew install jeff-tian/tools/git-agent-guard

cd ~/some/repo
git agent-guard init
git agent-guard check

# Restore the original hooks when no longer needed.
git agent-guard uninstall
```

`init` wraps `pre-commit` and `pre-push` in the active hooks directory. It does
not change `core.hooksPath`; with no configuration, Git's own hooks directory
is used. Existing hooks are moved to sibling `.git-agent-guard-original`
files and run after the guard, preserving their arguments, stdin and exit
status. `prepare-commit-msg` (including the DCO hook) is left untouched.
Repeated installation is safe and upgrades hooks from earlier versions in
place; uninstall restores the original hooks and refuses to overwrite later
edits.

With git-dco 0.1.1 or newer, `git dco init` and `git agent-guard init` can run
in either order; repeated installs and uninstalling one leave the other intact.
Changing `core.hooksPath` manually (or configuring a global path) still selects
another directory: rerun both checks after such changes. Inherited global or
system hooks paths are not modified by per-repo installation; choose a
repository-local hooks directory, preserving your existing hooks, first.

The guard detects nonempty `AI_AGENT` or `COPILOT_AGENT_SESSION_ID`.
Human terminals without those markers are unaffected. Agent launchers must
set a marker; unmarked agents cannot be detected.

When the user explicitly authorizes a commit or a push, the agent passes that
single command with a nonempty `GIT_AGENT_GUARD_ALLOW`:

```sh
GIT_AGENT_GUARD_ALLOW=1 git commit -m "message"
GIT_AGENT_GUARD_ALLOW=1 git push
```

The variable relaxes nothing else: without it the hooks still block agent
sessions, and it never modifies installed hooks.

GitHub cloud agents commit and push by design and have no human terminal, so a
nonempty `COPILOT_AGENT_CALLBACK_URL` (set by the cloud runtime for the session
that reports back to GitHub) skips the check and prints
`git-agent-guard: cloud agent session, guard skipped` to stderr. Local Copilot
sessions do not set that variable and stay guarded.

This is an accident guard, not a security boundary: repository agent
instructions must also prohibit `--no-verify`, clearing markers, setting
`GIT_AGENT_GUARD_ALLOW`, and modifying hooks to bypass it.

Installation is per repository/machine and must be repeated after cloning;
it does not run automatically during `brew install` or `git clone`.
Only Homebrew packaging is provided for this tool, not Scoop.

#### Global install

```sh
git agent-guard init --global
git agent-guard check --global
git agent-guard uninstall --global
```

`--global` wraps `pre-commit` and `pre-push` in the global `core.hooksPath`
(default `~/.githooks`, the same directory `git dco init --global` uses) and
sets that path when it is unset, so every repository is covered without a
per-repo install. A global hooks path normally hides each repository's own
`.git/hooks`; the global guard therefore runs the repository's own
`pre-commit`/`pre-push` after the check, unless an existing global hook was
wrapped, in which case that hook runs instead. Other hook types follow plain
Git semantics.

Repositories with a local `core.hooksPath` (for example husky) override the
global path and are not covered; `check --global` warns about this, and
`git agent-guard init` adds the guard there. `uninstall --global` restores
wrapped hooks but leaves `core.hooksPath` unchanged because the directory may
be shared with other hooks; unset it manually if nothing else uses it.

### `id6-mail-mcp`

Local stdio MCP server that lets AI agents search and read the signed-in user's
Outlook mailbox through [id6](https://id6.fly.dev/). Read-only, with no send or
delete tools.

```sh
brew install jeff-tian/tools/id6-mail-mcp
```

Requires an id6 account with Outlook connected at `https://id6.fly.dev/outlook`.
See the
[id6-mail-mcp README](https://github.com/Jeff-Tian/id6-mail-mcp) for MCP client
configuration and the `search_mail` / `get_mail` tools.

## Running tests

From the repository root, run the `git-auto-commit` tests with Bash:

```bash
bash tests/git-auto-commit.sh
bash tests/git-agent-guard.sh
bash tests/git-dco.sh
```

With RTK installed, the equivalent command is:

```bash
rtk proxy bash tests/git-auto-commit.sh
```

Do not use `sh tests/git-auto-commit.sh`: explicitly invoking `sh` ignores the
script's Bash shebang. Different shell variable-scoping behavior can leak mock
values between test cases and cause failures. The tests use a temporary Git
repository and a mock Copilot CLI; no Copilot login or AI requests are needed.

## Releasing a new version

1. Commit the source changes first. The bump script records `HEAD` as the
   formula's `revision`, so that commit must already contain the source.
2. Run `./scripts/bump-version.sh <tool-name> [new-version]`. It updates
   `version` and `revision` in `Formula/<tool-name>.rb`, `.version` in
   `bucket/<tool-name>.json` when present, and a hardcoded `VERSION=` in
   `bin/<tool-name>` when the formula installs the script as-is (scripts whose
   formula injects the version with `inreplace` are skipped). Omit
   `new-version` for a minor bump (e.g. `0.5.0` → `0.6.0`).
3. Review the diff, then commit the version metadata and push `main`. The
   auto-release workflow creates the `<tool-name>-v<new-version>` tag and
   GitHub release; do not create the tag manually.

NuGet-backed formulas such as `id6-mail-mcp` are exempt from the steps above:
the `bump-nuget-formulas` workflow checks NuGet hourly and updates the formula
version, URL and SHA256 automatically.

## License

MIT
