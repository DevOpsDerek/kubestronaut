# shellcheck shell=bash
ip() { kubectl -n ckne-02 exec client -- dig +short +time=2 +tries=4 "$1" | tail -1; }
want=$(kubectl -n ckne-02 get svc db -o jsonpath='{.spec.clusterIP}')
eq "db.corp.internal resolves to the Service" "$want" ip db.corp.internal
eq "cluster names still work" "$want" ip db.ckne-02.svc.cluster.local
finish
