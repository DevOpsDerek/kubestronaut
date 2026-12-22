# shellcheck shell=bash
n=kubestronaut-worker2
eq "the node is cordoned" true kubectl get node "$n" -o jsonpath='{.spec.unschedulable}'
eq "only DaemonSet Pods are left on it" 0 sh -c "kubectl get pods -A --field-selector spec.nodeName=$n -o json | jq '[.items[] | select(.metadata.deletionTimestamp == null) | select((.metadata.ownerReferences // []) | map(.kind) | index(\"DaemonSet\") | not)] | length'"
eq "shop still has 3 ready replicas" 3 kubectl -n cka-16 get deploy shop -o jsonpath='{.status.readyReplicas}'
finish
