# shellcheck shell=bash
q() { kubectl -n ckad-07 get quota team -o json | jq -r '.spec.hard | "\(.pods) \(.["requests.cpu"]) \(.["requests.memory"])"'; }
eq "quota" "5 1 1Gi" q
eq "pod got the default requests" "100m 64Mi" kubectl -n ckad-07 get pod plain -o jsonpath='{.spec.containers[0].resources.requests.cpu} {.spec.containers[0].resources.requests.memory}'
eq "pod got the default limit" 128Mi kubectl -n ckad-07 get pod plain -o jsonpath='{.spec.containers[0].resources.limits.memory}'
eq "defaults come from the LimitRange" Container kubectl -n ckad-07 get limitrange defaults -o jsonpath='{.spec.limits[0].type}'
finish
