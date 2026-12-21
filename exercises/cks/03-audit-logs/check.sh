# shellcheck shell=bash
log() { on_node "$CP_NODE" cat /var/log/kubernetes/audit/audit.log; }
flag() { on_node "$CP_NODE" grep -q -- "$1" /etc/kubernetes/manifests/kube-apiserver.yaml; }
ok "API server is healthy" kubectl get --raw /readyz
ok "log is kept 7 days" flag --audit-log-maxage=7
ok "at most 2 backups" flag --audit-log-maxbackup=2
kubectl -n cks-03 get secret watched >/dev/null; kubectl -n cks-03 get configmap >/dev/null; sleep 2
events=$(log 2>/dev/null | grep '"namespace":"cks-03"') || true
ok "Secret reads are logged" grep -q '"name":"watched"' <<<"$events"
ok "level is Metadata" grep -q '"level":"Metadata"' <<<"$events"
no "Secret contents are not logged" grep -q '"responseObject"' <<<"$events"
no "other resources are not logged" grep -q '"resource":"configmaps"' <<<"$events"
finish
