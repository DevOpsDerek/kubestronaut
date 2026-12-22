# shellcheck shell=bash
if on_node "$CP_NODE" test -f /etc/kubernetes/kube-scheduler.yaml.lab; then
  on_node "$CP_NODE" mv /etc/kubernetes/kube-scheduler.yaml.lab /etc/kubernetes/manifests/kube-scheduler.yaml
  sleep 5
  healthy() { [[ $(on_node "$CP_NODE" curl -sk --max-time 5 https://127.0.0.1:10259/readyz) == ok ]]; }
  retry 120 healthy
fi
