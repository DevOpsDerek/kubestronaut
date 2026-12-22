# shellcheck shell=bash
new_ns cks-18
m=/etc/kubernetes/manifests/kube-apiserver.yaml
on_node "$CP_NODE" sh -c "cp -n $m /etc/kubernetes/kube-apiserver.yaml.cks18; sed -i 's/--enable-admission-plugins=NodeRestriction$/--enable-admission-plugins=NamespaceLifecycle,ServiceAccount/; s/--enable-admission-plugins=NodeRestriction,/--enable-admission-plugins=/; s/,NodeRestriction//' $m"
wait_api
asworker() { on_node "$WORKER_NODE" kubectl --kubeconfig /etc/kubernetes/kubelet.conf "$@"; }
# The old API server may answer for a few seconds more; retry until the new one accepts the label.
retry 180 asworker label node "$WORKER_NODE" node-restriction.kubernetes.io/pool=trusted --overwrite
