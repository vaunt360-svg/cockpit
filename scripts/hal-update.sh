#!/bin/sh
# Updates a cockpit that runs from a checkout of its own (a live worktree): pulls its branch, builds the release binary,
# updates the Claude plugin from it, installs the Herdr app's layout and mod from it and restarts the hub. herdr-core
# keeps running; restart it yourself when the Herdr app should take everything new.
#
#   sh scripts/hal-update.sh [<live checkout>]
#
# The live checkout is the argument, else COCKPIT_LIVE, else the checkout holding this script. COCKPIT_CLAUDE_HOME, else
# CLAUDE_CONFIG_DIR, names the Claude folder the plugin is installed in; the marketplace is `cockpit`.
set -eu
PATH="/opt/homebrew/opt/rustup/bin:$HOME/.cargo/bin:/opt/homebrew/bin:/usr/local/bin:$HOME/.local/bin:$PATH"

live=${1:-${COCKPIT_LIVE:-$(cd "$(dirname "$0")/.." && pwd)}}
live=$(cd "$live" && pwd)
[ -f "$live/app/mods/cockpit/main.js" ] || { echo "hal-update: no cockpit checkout in $live" >&2; exit 1; }
claude_dir=${COCKPIT_CLAUDE_HOME:-${CLAUDE_CONFIG_DIR:-}}
bin="$live/herdr/tui/target/release/cockpit"

step() { printf '\n== %s\n' "$*"; }

step "pull $(git -C "$live" rev-parse --abbrev-ref HEAD) in $live"
git -C "$live" pull --ff-only

step "cargo build --release"
(cd "$live/herdr/tui" && cargo build --release --locked)
[ -x "$bin" ] || { echo "hal-update: the build left no $bin" >&2; exit 1; }

step "Claude plugin cockpit@cockpit${claude_dir:+ in $claude_dir}"
if command -v claude >/dev/null 2>&1; then
  if [ -n "$claude_dir" ]; then export CLAUDE_CONFIG_DIR="$claude_dir"; fi
  claude plugin marketplace update cockpit
  # A fork keeps its version number, so an update that finds the same version is not enough: the plugin is installed again.
  claude plugin uninstall cockpit@cockpit >/dev/null || true
  claude plugin install cockpit@cockpit || { echo "hal-update: the plugin did not install again: claude plugin install cockpit@cockpit" >&2; exit 1; }
else
  echo "claude is not on the PATH: the plugin stays as it is" >&2
fi

step "Herdr app layout and mod"
"$bin" app install --from "$live/app"

step "hub restart"
"$bin" hub stop || true
"$bin" hub start >/dev/null
echo "the hub runs $("$bin" --version 2>/dev/null || echo "$bin")"

printf '\nDone. Restart herdr-core yourself when the Herdr app should load the new build; idle Claude sessions take the\nplugin with /reload-plugins or a new session.\n'
