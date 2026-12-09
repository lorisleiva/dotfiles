# Profile `agent`: runs last at creation, as the VM's user while it still has
# sudo. Installs build dependencies, then locks the agent in: no route to the
# Tailscale range except the allowed hosts (ALLOW_IPS, named in ALLOW_HOSTS),
# and no sudo or docker.
# Lima's own admin user keeps its sudo (it manages the VM; its SSH key never
# enters the VM).
set -euo pipefail

# System packages: the last chance, sudo is removed below. Everything else
# comes from Nix (modules/home), which needs no root.
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y -qq \
  build-essential pkg-config cmake clang llvm libclang-dev libssl-dev \
  libudev-dev zlib1g-dev protobuf-compiler libprotobuf-dev nftables

# Firewall: no Tailscale range, except the allowed hosts. Their names go in
# comments, which the agent can read (the file stays world-readable).
{
  echo '#!/usr/sbin/nft -f'
  [ -z "$ALLOW_HOSTS" ] || echo "# Allowed tailnet hosts: $ALLOW_HOSTS"
  echo 'table inet agentvm {}'
  echo 'delete table inet agentvm'
  echo 'table inet agentvm {'
  echo '  chain out {'
  echo '    type filter hook output priority 0; policy accept;'
  [ -z "$ALLOW_IPS" ] || echo "    ip daddr { $ALLOW_IPS } accept"
  echo '    ip daddr 100.64.0.0/10 reject'
  echo '    ip6 daddr fd7a:115c:a1e0::/48 reject'
  echo '  }'
  echo '}'
} | sudo tee /etc/nftables.conf >/dev/null
sudo systemctl enable --now nftables
sudo nft -f /etc/nftables.conf

# Remove every route to root for the agent user.
sudo systemctl disable --now docker.service docker.socket 2>/dev/null || true
sudo gpasswd -d "$USER" docker 2>/dev/null || true
sudo gpasswd -d "$USER" sudo 2>/dev/null || true
sudo rm -f "/etc/sudoers.d/$USER"
