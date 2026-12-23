# shellcheck shell=bash
h=shop.ckne21.lab
accepted() { kubectl -n ckne-21 get httproute shop -o jsonpath='{.status.parents[0].conditions[?(@.type=="Accepted")].status}' 2>/dev/null; }
is_accepted() { [[ $(accepted) == True ]]; }
retry 10 is_accepted || true # the gateway writes the route's status a moment after the route is created
eq "the route is accepted by the gateway" True accepted
who() { web "$h" "$1" "${@:2}" | sed -n 's/^Hostname: \(v[12]\)-.*/\1/p'; }
canary() { [[ $(who / -H 'x-canary: always') == v2 ]]; }
ok "x-canary: always goes to v2" retry 20 canary
eq "/beta/cart goes to v2" v2 who /beta/cart
eq "other requests go to v1" v1 who /cart
eq "a different header value goes to v1" v1 who / -H 'x-canary: never'
finish
