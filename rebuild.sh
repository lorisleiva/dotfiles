#!/usr/bin/env bash
# Applies the config to this machine.
# Usage: ./rebuild.sh [profile]   (the profile bootstrap.sh used is remembered;
# pass one to set or change it, e.g. `./rebuild.sh main` the first time).
set -euo pipefail
DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
PROFILE_FILE="$HOME/.config/dotfiles/profile"

if [ -n "${1:-}" ]; then
  PROFILE="$1"
  mkdir -p "$(dirname "$PROFILE_FILE")"
  echo "$PROFILE" > "$PROFILE_FILE"
elif [ -f "$PROFILE_FILE" ]; then
  PROFILE="$(cat "$PROFILE_FILE")"
else
  echo "No profile remembered for this machine. Run once with one: ./rebuild.sh <profile> (main, server-agents or server-apps)"
  exit 1
fi

# On a Mac with an agents account (another, less trusted account), apply only
# what a trusted key signed: pull from origin only if its tip is signed, and
# refuse uncommitted changes. This runs before any new commit lands, so a
# commit can't switch the check off unless a trusted key signed it. The trusted
# keys live outside the repo, in ~/.config/dotfiles/allowed_signers, one per
# line (`<name> namespaces="git" <key type> <key>`), e.g. seeded once from
# GitHub: curl -s https://api.github.com/users/<you>/ssh_signing_keys |
#   jq -r '.[] | "<you> namespaces=\"git\" \(.key)"' > ~/.config/dotfiles/allowed_signers
SIGNERS="$HOME/.config/dotfiles/allowed_signers"
ACCOUNTS="$(nix eval "path:$DIR#darwinConfigurations.$PROFILE.config.home-manager.users" \
  --apply 'u: builtins.length (builtins.attrNames u)')"
if [ "$ACCOUNTS" -gt 1 ]; then
  if [ ! -f "$SIGNERS" ]; then
    echo "This Mac has an agents account, so only signed commits are applied. Create $SIGNERS first (see rebuild.sh)."
    exit 1
  fi
  if [ -n "$(git -C "$DIR" status --porcelain)" ]; then
    echo "Uncommitted changes in $DIR: on this Mac only signed commits are applied."
    exit 1
  fi
  verify=(-c gpg.ssh.allowedSignersFile="$SIGNERS")
  git -C "$DIR" fetch --quiet origin
  if ! git -C "$DIR" "${verify[@]}" merge --quiet --ff-only --verify-signatures '@{u}'; then
    echo "Not pulled: origin's tip isn't signed by a trusted key (or isn't a fast-forward)."
    exit 1
  fi
  if ! git -C "$DIR" "${verify[@]}" verify-commit HEAD >/dev/null 2>&1; then
    echo "Not applied: HEAD isn't signed by a trusted key."
    exit 1
  fi
  # Warn (never block) when the GitHub account owning origin lists other
  # signing keys than the trusted ones, e.g. after adding or revoking a key.
  owner="$(git -C "$DIR" remote get-url origin | sed -E 's#.*github\.com[:/]([^/]+)/.*#\1#')"
  if github="$(curl -fs --max-time 10 "https://api.github.com/users/$owner/ssh_signing_keys" | jq -r '.[].key' | awk '{ print $1, $2 }' | sort)"; then
    trusted="$(awk '{ print $3, $4 }' "$SIGNERS" | sort)"
    [ "$github" = "$trusted" ] || echo "Warning: $owner's signing keys on GitHub differ from $SIGNERS. Update it if that change was yours."
  fi
fi

ln -sfn "$DIR" ~/.dotfiles
exec sudo darwin-rebuild switch --flake "$HOME/.dotfiles#$PROFILE"
