# shellcheck shell=bash
if on_node "$CP_NODE" test -f /etc/kubernetes/kube-scheduler.yaml.lab; then
  on_node "$CP_NODE" mv /etc/kubernetes/kube-scheduler.yaml.lab /etc/kubernetes/manifests/kube-scheduler.yaml
  sleep 5
  retry 120 kubectl -n kube-system wait --for=condition=Ready "pod/kube-scheduler-$CP_NODE" --timeout=20s
fi
