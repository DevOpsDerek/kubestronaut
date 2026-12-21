# shellcheck shell=bash
beta() { for _ in 1 2 3 4 5 6 7 8; do [[ $(web split.example.com /hostname -H 'x-beta: true') == v2-* ]] || return 1; done; }
n=0; for _ in {1..100}; do if [[ $(web split.example.com /hostname) == v2-* ]]; then n=$((n + 1)); fi; done
ok "beta header always reaches v2" beta
ok "about 10% of the rest reaches v2 (got $n of 100)" test "$n" -ge 3 -a "$n" -le 20
finish
