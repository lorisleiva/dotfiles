#!/usr/bin/env bash
# Takes a fresh Mac from nothing to a built nix-darwin config.
# Usage: ./bootstrap.sh <profile>   (a darwinConfigurations name in flake.nix: main, server-agents, server-apps)
# Run this once, in Terminal on the Mac itself. After it finishes, use
# ./rebuild.sh for every later change.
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
elif [ -n "${SSH_CONNECTION:-}" ]; then
  # Over SSH, macOS stops the installer writing /etc/fstab, half way through.
  echo "    Nix can't be installed over SSH: run this in Terminal on the Mac itself."
  exit 1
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

echo "==> Step 3b: the agents account, if this profile has one"
# Any Home Manager user besides the admin is the profile's agents account. It
# must exist already as a Standard (non-admin) user, made in System Settings
# → Users & Groups; it gets its own clone of this repo, which only shapes
# its own environment (root only ever applies the admin's clone).
AGENT_USERS="$(nix eval --json "path:$DIR#darwinConfigurations.$PROFILE.config.home-manager.users" \
  --apply "u: builtins.filter (n: n != \"$PROFILE_USER\") (builtins.attrNames u)" | tr -d '[]"' | tr ',' ' ')"
for AGENT in $AGENT_USERS; do
  if ! id "$AGENT" >/dev/null 2>&1; then
    echo "    Create the \"$AGENT\" account first: System Settings → Users & Groups → Add User, type Standard."
    exit 1
  fi
  if dseditgroup -o checkmember -m "$AGENT" admin >/dev/null 2>&1; then
    echo "    \"$AGENT\" is an administrator: make it a Standard user (System Settings → Users & Groups)."
    exit 1
  fi
  AGENT_HOME="$(dscl . -read "/Users/$AGENT" NFSHomeDirectory | awk '{ print $2 }')"
  if [ ! -d "$AGENT_HOME/Code/dotfiles/.git" ]; then
    ORIGIN="$(git -C "$DIR" remote get-url origin | sed -E 's#^git@github.com:#https://github.com/#')"
    sudo -H -u "$AGENT" mkdir -p "$AGENT_HOME/Code"
    # From /, with its own home: the admin's home is closed to that account.
    sudo -H -u "$AGENT" git -C / clone --quiet "$ORIGIN" "$AGENT_HOME/Code/dotfiles"
  fi
  sudo -H -u "$AGENT" ln -sfn "$AGENT_HOME/Code/dotfiles" "$AGENT_HOME/.dotfiles"
  echo "    $AGENT: standard account, own clone at $AGENT_HOME/Code/dotfiles"
done

echo "==> Step 4: first darwin-rebuild switch"
NIX_BIN="$(command -v nix)"
sudo "$NIX_BIN" run github:nix-darwin/nix-darwin/nix-darwin-26.05#darwin-rebuild -- \
  switch --flake "$HOME/.dotfiles#$PROFILE"

echo "==> Done. Log out and back in (fonts installed by the first switch only"
echo "    show up in apps after that), then use ./rebuild.sh for future changes."
