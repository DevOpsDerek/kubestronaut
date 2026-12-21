# shellcheck shell=bash
eq "scheduler is ready" True kubectl -n kube-system get pod "kube-scheduler-$CP_NODE" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}'
eq "pod is running" Running kubectl -n cka-07 get pod stuck -o jsonpath='{.status.phase}'
ok "it was scheduled, not pinned" grep -q Scheduled <<<"$(kubectl -n cka-07 get events --field-selector involvedObject.name=stuck -o jsonpath='{.items[*].reason}')"
finish
