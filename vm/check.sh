# Checks every VM runs for `vm check`; the profile's check.sh is appended.
row() { printf '  %-24s %s\n' "$1" "$2"; }
gen="$(home-manager generations 2>/dev/null | head -1 | cut -d' ' -f1,2)"
row "home manager" "${gen:-MISSING (bad)}"
row "node" "$(node --version 2>/dev/null || echo 'MISSING (bad)')"
row "php" "$(php -r 'echo PHP_VERSION;' 2>/dev/null || echo 'MISSING (bad)')"
if pgrep -x nix-daemon >/dev/null; then row "nix daemon" "RUNNING (bad, want single-user)"; else row "nix daemon" "none (single-user)"; fi
if [ "$(hostname)" = "vm-$VM_NAME" ]; then row "hostname" "vm-$VM_NAME"; else row "hostname" "$(hostname) (bad, want vm-$VM_NAME)"; fi
