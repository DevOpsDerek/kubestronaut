# shellcheck shell=bash
conn() { kubectl -n ckad-14 exec "$1" -- /agnhost connect "$2" --timeout=2s; }
ok "frontend can reach api:8080" retry 10 conn frontend api:8080
no "other cannot reach api:8080" conn other api:8080
ok "api can reach db:5432" retry 10 conn api db:5432
no "api cannot reach other:8080" conn api other:8080
ok "api can still use DNS" conn api kube-dns.kube-system.svc.cluster.local:53
ok "other can still reach db:5432" conn other db:5432
eq "the Pods' labels were not changed" "api" kubectl -n ckad-14 get pod api -o jsonpath='{.metadata.labels.role}'
finish
