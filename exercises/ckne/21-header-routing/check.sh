# shellcheck shell=bash
h=shop.ckne21.lab
eq "the route is accepted by the gateway" True kubectl -n ckne-21 get httproute shop -o jsonpath='{.status.parents[0].conditions[?(@.type=="Accepted")].status}'
who() { web "$h" "$1" "${@:2}" | sed -n 's/^Hostname: \(v[12]\)-.*/\1/p'; }
canary() { [[ $(who / -H 'x-canary: always') == v2 ]]; }
ok "x-canary: always goes to v2" retry 20 canary
eq "/beta/cart goes to v2" v2 who /beta/cart
eq "other requests go to v1" v1 who /cart
eq "a different header value goes to v1" v1 who / -H 'x-canary: never'
finish
