# shellcheck shell=bash
kubectl drain kubestronaut-worker2 --ignore-daemonsets --delete-emptydir-data --force --timeout=180s
kubectl -n cka-16 rollout status deploy/shop --timeout=120s
kubectl get pods -A -o wide --field-selector spec.nodeName=kubestronaut-worker2
