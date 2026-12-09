# Runs once in every new VM, as its user while it still has sudo (piped over
# SSH by `vm create`). Root-only groundwork: Nix, the shell, the hostname.
set -euo pipefail

sudo apt-get update -qq
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq curl git xz-utils zsh

# Single-user Nix: /nix belongs to the user, so no root daemon is needed.
sudo install -d -o "$USER" -g "$USER" /nix

# Non-interactive SSH sessions (`ssh vm cmd`, as `vm update` and `git ship`
# use) take PATH from /etc/environment, which coop already writes. Put Nix's
# profile and fnm's default Node in it (pam_env expands nothing: literal paths).
extra="$HOME/.nix-profile/bin:$HOME/.local/share/fnm/aliases/default/bin"
if ! grep -q "^PATH=\"$extra:" /etc/environment; then
  if grep -q '^PATH="' /etc/environment; then
    sudo sed -i "s|^PATH=\"|PATH=\"$extra:|" /etc/environment
  else
    echo "PATH=\"$extra:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin\"" | sudo tee -a /etc/environment >/dev/null
  fi
fi

# zsh as the login shell (configured by Home Manager), and user services
# (such as Paseo's) running from boot without anyone logged in.
sudo chsh -s /usr/bin/zsh "$USER"
sudo loginctl enable-linger "$USER"

# Hostname vm-<name>, as shown in the prompt over SSH. Lima's cloud-init would
# reset it to lima-coop-<name> on every boot.
echo 'preserve_hostname: true' | sudo tee /etc/cloud/cloud.cfg.d/99-vm-hostname.cfg >/dev/null
sudo hostnamectl set-hostname "vm-$VM_NAME"
