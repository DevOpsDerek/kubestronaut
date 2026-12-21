# shellcheck shell=bash
eq "node is Ready" True kubectl get node "$WORKER_NODE" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}'
ok "kubelet is running" on_node "$WORKER_NODE" systemctl is-active kubelet
finish
