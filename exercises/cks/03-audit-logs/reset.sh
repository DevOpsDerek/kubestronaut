# shellcheck shell=bash
if on_node "$CP_NODE" test -f /etc/kubernetes/kube-apiserver.yaml.cks03; then
  on_node "$CP_NODE" mv /etc/kubernetes/kube-apiserver.yaml.cks03 /etc/kubernetes/manifests/kube-apiserver.yaml
  wait_api
fi
on_node "$CP_NODE" rm -rf /etc/kubernetes/audit /var/log/kubernetes/audit
