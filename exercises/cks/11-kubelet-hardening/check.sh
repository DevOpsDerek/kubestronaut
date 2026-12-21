# shellcheck shell=bash
# Call the worker's kubelet from the control plane node, without credentials.
kubelet_api() { on_node "$CP_NODE" curl -sk -o /dev/null -w '%{http_code}' --max-time 5 "https://$WORKER_NODE:10250/pods"; }
ok "node is Ready" kubectl wait --for=condition=Ready "node/$WORKER_NODE" --timeout=60s
eq "anonymous requests are rejected" 401 kubelet_api
ok "authorisation mode is Webhook" on_node "$WORKER_NODE" grep -Eq '^  mode: Webhook' /var/lib/kubelet/config.yaml
no "read-only port 10255 is closed" on_node "$CP_NODE" curl -s --max-time 5 "http://$WORKER_NODE:10255/pods"
ok "kubectl logs still work through the kubelet" kubectl -n kube-system logs --tail=1 -l k8s-app=kube-dns
finish
