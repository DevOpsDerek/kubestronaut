# shellcheck shell=bash
pod=$(kubectl -n cks-19 get pods -l app=frontend -o name | head -1)
kubectl -n cks-19 get "$pod" -o jsonpath='{range .status.initContainerStatuses[*]}{.name} {.imageID}{"\n"}{end}{range .status.containerStatuses[*]}{.name} {.imageID}{"\n"}{end}'
id() { kubectl -n cks-19 get "$pod" -o json | jq -r --arg n "$1" '[.status | (.initContainerStatuses // [])[], .containerStatuses[]] | .[] | select(.name == $n) | .imageID | sub("^docker.io/(library/)?"; "")'; }
setup=$(id setup) web=$(id web) helper=$(id helper)
kubectl -n cks-19 set image deploy/frontend "setup=$setup" "web=$web" "helper=$helper"
kubectl -n cks-19 rollout status deploy/frontend --timeout=120s
