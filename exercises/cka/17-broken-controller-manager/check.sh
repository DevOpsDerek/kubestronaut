# shellcheck shell=bash
eq "the controller manager is ready" True kubectl -n kube-system get pod "kube-controller-manager-$CP_NODE" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}'
eq "web has 2 ready Pods" 2 kubectl -n cka-17 get deploy web -o jsonpath='{.status.readyReplicas}'
ok "no backup manifest is left in the manifests folder" sh -c "! docker exec $CP_NODE ls /etc/kubernetes/manifests | grep -vqE '^(etcd|kube-apiserver|kube-controller-manager|kube-scheduler)\.yaml$'"
finish
