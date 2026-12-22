# shellcheck shell=bash
if on_node "$CP_NODE" test -f /etc/kubernetes/kube-apiserver.yaml.cks18; then
  on_node "$CP_NODE" mv /etc/kubernetes/kube-apiserver.yaml.cks18 /etc/kubernetes/manifests/kube-apiserver.yaml
  wait_api
fi
for l in node-restriction.kubernetes.io/pool node-restriction.kubernetes.io/probe node-restriction.kubernetes.io/cks18 cks18-self; do
  kubectl label node "$WORKER_NODE" "$l-" >/dev/null 2>&1 || true
done
