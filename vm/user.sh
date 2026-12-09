# Runs once in every new VM, as its user, after system.sh and after `vm
# create` pushed this Mac's dotfiles to ~/Code/dotfiles. Expects PROFILE and,
# optionally, PASEO_LISTEN. Installs Nix and applies Home Manager config
# vm-$PROFILE; later changes go through `vm update` (or `vm-switch` inside).
set -euo pipefail

curl -fsSL --retry 3 https://nixos.org/nix/install | sh -s -- --no-daemon --no-modify-profile
# shellcheck disable=SC1091
. "$HOME/.nix-profile/etc/profile.d/nix.sh"

mkdir -p ~/.config/vm
echo "$PROFILE" > ~/.config/vm/profile
if [ -n "${PASEO_LISTEN:-}" ]; then
  echo "PASEO_LISTEN=$PASEO_LISTEN" > ~/.config/vm/paseo.env
fi
ln -sfn ~/Code/dotfiles ~/.dotfiles

hm="$(nix --extra-experimental-features 'nix-command flakes' build --no-link --print-out-paths \
  "$HOME/Code/dotfiles#homeConfigurations.vm-$PROFILE.activationPackage")"
HOME_MANAGER_BACKUP_EXT=backup "$hm/activate"
