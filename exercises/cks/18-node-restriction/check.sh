# shellcheck shell=bash
ok "NodeRestriction is enabled" sh -c "docker exec $CP_NODE grep -- --enable-admission-plugins= /etc/kubernetes/manifests/kube-apiserver.yaml | grep -q NodeRestriction"
ok "the other plugins are kept" sh -c "docker exec $CP_NODE grep -- --enable-admission-plugins= /etc/kubernetes/manifests/kube-apiserver.yaml | grep -q ServiceAccount"
eq "the API server is ready" ok kubectl get --raw /readyz
asworker() { on_node "$WORKER_NODE" kubectl --kubeconfig /etc/kubernetes/kubelet.conf "$@"; }
no "the kubelet cannot set node-restriction labels on itself" asworker label node "$WORKER_NODE" "node-restriction.kubernetes.io/cks18=v$RANDOM" --overwrite
ok "it can still set ordinary labels on itself" asworker label node "$WORKER_NODE" cks18-self=yes --overwrite
eq "the pool label is gone" "" kubectl get node "$WORKER_NODE" -o jsonpath='{.metadata.labels.node-restriction\.kubernetes\.io/pool}'
finish
