# shellcheck shell=bash
# Ask the process itself: its mirror Pod's Ready status can lag a manifest change by several seconds.
eq "the controller manager answers its health check" ok on_node "$CP_NODE" curl -sk --max-time 5 https://127.0.0.1:10257/healthz
eq "web has 2 ready Pods" 2 kubectl -n cka-17 get deploy web -o jsonpath='{.status.readyReplicas}'
ok "no backup manifest is left in the manifests folder" sh -c "! docker exec $CP_NODE ls /etc/kubernetes/manifests | grep -vqE '^(etcd|kube-apiserver|kube-controller-manager|kube-scheduler)\.yaml$'"
finish
