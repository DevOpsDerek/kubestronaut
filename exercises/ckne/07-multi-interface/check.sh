# shellcheck shell=bash
addr() { kubectl -n ckne-07 exec "$1" -- ip -4 -o addr show net1 | sed -n 's|.*inet \([0-9.]*\)/.*|\1|p'; }
A=$(addr a 2>/dev/null) || true; B=$(addr b 2>/dev/null) || true
ok "a has net1 on 192.168.50.0/24" grep -q '^192\.168\.50\.' <<<"$A"
ok "b has net1 on 192.168.50.0/24" grep -q '^192\.168\.50\.' <<<"$B"
ok "a still has its cluster interface" kubectl -n ckne-07 exec a -- ip addr show eth0
ok "a can ping b over net1" kubectl -n ckne-07 exec a -- ping -c 2 -W 2 -I net1 "${B:-none}"
finish
