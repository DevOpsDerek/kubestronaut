# shellcheck shell=bash
if on_node "$CP_NODE" test -f /etc/kubernetes/kube-controller-manager.yaml.lab; then
  on_node "$CP_NODE" mv /etc/kubernetes/kube-controller-manager.yaml.lab /etc/kubernetes/manifests/kube-controller-manager.yaml
  sleep 10
  healthy() { [[ $(on_node "$CP_NODE" curl -sk --max-time 5 https://127.0.0.1:10257/healthz) == ok ]]; }
  retry 180 healthy
fi
