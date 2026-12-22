# shellcheck shell=bash
eq "Service db is headless" None kubectl -n ckne-15 get svc db -o jsonpath='{.spec.clusterIP}'
eq "the StatefulSet was not changed" "db 3" kubectl -n ckne-15 get sts db -o jsonpath='{.spec.serviceName} {.spec.replicas}'
ip1=$(kubectl -n ckne-15 get pod db-1 -o jsonpath='{.status.podIP}')
resolves() { kubectl -n ckne-15 exec client -- nslookup db-1.db.ckne-15.svc.cluster.local 2>/dev/null | grep -q "Address: $ip1"; }
ok "db-1.db resolves to db-1's IP ($ip1)" retry 30 resolves
ok "client reaches db-2.db:5432" kubectl -n ckne-15 exec client -- wget -qO- -T 3 http://db-2.db:5432/hostname
eq "db-2.db answers from db-2" db-2 kubectl -n ckne-15 exec client -- wget -qO- -T 3 http://db-2.db:5432/hostname
finish
