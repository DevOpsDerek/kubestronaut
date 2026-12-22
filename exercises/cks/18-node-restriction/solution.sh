# shellcheck shell=bash
on_node "$CP_NODE" grep -n admission /etc/kubernetes/manifests/kube-apiserver.yaml
on_node "$CP_NODE" sed -i 's/--enable-admission-plugins=\(.*\)$/--enable-admission-plugins=NodeRestriction,\1/' /etc/kubernetes/manifests/kube-apiserver.yaml
# Wait until the restarted API server enforces it.
denied() {
  local out
  out=$(on_node "$WORKER_NODE" kubectl --kubeconfig /etc/kubernetes/kubelet.conf label node "$WORKER_NODE" node-restriction.kubernetes.io/probe=x --overwrite 2>&1) || true
  [[ $out == *"not allowed to modify labels"* ]]
}
wait_api
retry 180 denied
kubectl label node "$WORKER_NODE" node-restriction.kubernetes.io/pool-
