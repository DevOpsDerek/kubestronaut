# shellcheck shell=bash
get() { kubectl -n ckne-13 exec "$1" -- /agnhost connect api:80 --timeout=3s; }
eq "there is still one policy" api kubectl -n ckne-13 get netpol -o jsonpath='{.items[*].metadata.name}'
ok "client reaches api" get client
no "intruder cannot" get intruder
finish
