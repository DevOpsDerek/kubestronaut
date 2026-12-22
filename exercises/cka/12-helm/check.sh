# shellcheck shell=bash
st() { helm -n cka-12 status web -o json | jq -r "$1"; }
eq "release web is deployed" deployed st .info.status
ok "release web has been upgraded at least once" test "$(st .version)" -ge 2
eq "3 replicas are ready" 3 kubectl -n cka-12 get deploy web-webapp -o jsonpath='{.status.readyReplicas}'
eq "the Service is NodePort" NodePort kubectl -n cka-12 get svc web-webapp -o jsonpath='{.spec.type}'
eq "the chart files were not edited" "replicaCount: 1" grep '^replicaCount' "$ROOT/work/cka-12/webapp/values.yaml"
no "release old is gone" helm -n cka-12 status old
finish
