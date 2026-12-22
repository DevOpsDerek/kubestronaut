# shellcheck shell=bash
conn() { kubectl -n ckne-17 exec "$1" -- /agnhost connect "$2" --timeout=2s; }
for p in default-deny allow-dns; do ok "policy $p exists" kubectl -n ckne-17 get netpol "$p"; done
eq "default-deny selects every Pod, both directions" '{} Ingress Egress' sh -c "kubectl -n ckne-17 get netpol default-deny -o json | jq -r '\"\(.spec.podSelector | tostring) \(.spec.policyTypes | join(\" \"))\"'"
ok "app reaches db:5432" retry 10 conn app db:5432
no "app cannot reach cache:6379" conn app cache:6379
no "cache cannot reach db:5432" conn cache db:5432
no "db cannot reach app:8080" conn db app:8080
ok "every Pod can resolve names" sh -c "for p in app db cache; do kubectl -n ckne-17 exec \$p -- /agnhost connect kube-dns.kube-system.svc.cluster.local:53 --timeout=3s || exit 1; done"
no "DNS egress is limited to CoreDNS (the API server is not reachable)" conn app kubernetes.default.svc.cluster.local:443
finish
