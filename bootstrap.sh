#!/usr/bin/env bash
# Takes a fresh Mac from nothing to a built nix-darwin config.
# Usage: ./bootstrap.sh <profile>   (a darwinConfigurations name in flake.nix: main, server-agents, server-apps)
# Run this once. After it finishes, use ./rebuild.sh for every later change.
set -euo pipefail

DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
PROFILE="${1:-}"
PROFILE_FILE="$HOME/.config/dotfiles/profile"

if [ -z "$PROFILE" ]; then
  echo "Usage: ./bootstrap.sh <profile>   (main, server-agents or server-apps)"
  exit 1
fi

# Every step is safe to repeat: if one fails (a flaky Homebrew download, say),
# fix the cause and rerun this script rather than ./rebuild.sh.
trap 'echo; echo "bootstrap: failed. Fix the cause above, then rerun ./bootstrap.sh $PROFILE" >&2' ERR

echo "==> Step 1: Determinate Nix"
if command -v nix >/dev/null 2>&1; then
  echo "    nix already installed, skipping"
else
  curl --proto '=https' --tlsv1.2 -sSf -L https://install.determinate.systems/nix \
    | sh -s -- install --no-confirm
  # shellcheck disable=SC1091
  . /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
fi

echo "==> Step 2: check the \"$PROFILE\" profile is for this account"
# Each profile names its macOS account in flake.nix; nothing here edits the repo.
PROFILE_USER="$(nix eval --raw "path:$DIR#darwinConfigurations.$PROFILE.config.system.primaryUser")"
if [ "$PROFILE_USER" != "$(whoami)" ]; then
  echo "    The \"$PROFILE\" profile is for the \"$PROFILE_USER\" account, but you are \"$(whoami)\"."
  echo "    Run it from that account, or add a profile for this one in flake.nix."
  exit 1
fi

echo "==> Step 3: symlink this repo to ~/.dotfiles and remember the profile"
ln -sfn "$DIR" ~/.dotfiles
mkdir -p "$(dirname "$PROFILE_FILE")"
echo "$PROFILE" > "$PROFILE_FILE"

echo "==> Step 4: first darwin-rebuild switch"
NIX_BIN="$(command -v nix)"
sudo "$NIX_BIN" run github:nix-darwin/nix-darwin/nix-darwin-26.05#darwin-rebuild -- \
  switch --flake "$HOME/.dotfiles#$PROFILE"

echo "==> Done. Log out and back in (fonts installed by the first switch only"
echo "    show up in apps after that), then use ./rebuild.sh for future changes."
