# shellcheck shell=bash
get() { kubectl -n cks-02 exec "$1" -- /agnhost connect "$2" --timeout=3s; }
ok "a policy selects every pod for both directions" jq -e '[.items[].spec|select((.podSelector|length)==0 and (.policyTypes|contains(["Ingress","Egress"])))]|length>0' <<<"$(kubectl -n cks-02 get netpol -o json)"
ok "client reaches api by name" get client api:80
no "intruder cannot reach api" get intruder api:80
no "client cannot reach the API server" get client kubernetes.default:443
finish
