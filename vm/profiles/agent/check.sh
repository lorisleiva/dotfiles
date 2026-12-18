# Profile `agent` checks, run in the VM by `vm check` after the common ones.
if sudo -n true 2>/dev/null; then row "agent sudo" "PRESENT (bad)"; else row "agent sudo" "removed"; fi
if id -nG | grep -qw docker; then row "docker group" "PRESENT (bad)"; else row "docker group" "removed"; fi
if curl -s -m 5 -o /dev/null http://100.100.100.100; then row "tailnet" "REACHABLE (bad)"; else row "tailnet" "blocked"; fi
