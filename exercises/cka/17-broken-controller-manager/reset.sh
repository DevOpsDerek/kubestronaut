# shellcheck shell=bash
if on_node "$CP_NODE" test -f /etc/kubernetes/kube-controller-manager.yaml.lab; then
  on_node "$CP_NODE" mv /etc/kubernetes/kube-controller-manager.yaml.lab /etc/kubernetes/manifests/kube-controller-manager.yaml
  sleep 10
  retry 180 kubectl -n kube-system wait --for=condition=Ready "pod/kube-controller-manager-$CP_NODE" --timeout=20s
fi
