# Profile `agent` checks, run in the VM by `vm check` after the common ones.
if sudo -n true 2>/dev/null; then row "agent sudo" "PRESENT (bad)"; else row "agent sudo" "removed"; fi
if id -nG | grep -qw docker; then row "docker group" "PRESENT (bad)"; else row "docker group" "removed"; fi
if curl -s -m 5 -o /dev/null http://100.100.100.100; then row "tailnet" "REACHABLE (bad)"; else row "tailnet" "blocked"; fi
listen="$(sed -n 's/^PASEO_LISTEN=//p' ~/.config/vm/paseo.env 2>/dev/null)"
if [ "$(systemctl --user is-active paseo)" = active ] && ss -ltn | grep -q " ${listen:-none} "; then
  row "paseo daemon" "active on $listen"
else
  row "paseo daemon" "NOT LISTENING (bad, want ${listen:-a port})"
fi
