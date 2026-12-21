# shellcheck shell=bash
if on_node "$WORKER_NODE" test -f /var/lib/kubelet/config.yaml.lab; then
  on_node "$WORKER_NODE" sh -c 'mv /var/lib/kubelet/config.yaml.lab /var/lib/kubelet/config.yaml; systemctl reset-failed kubelet; systemctl restart kubelet'
  sleep 5
  kubectl wait --for=condition=Ready "node/$WORKER_NODE" --timeout=120s
fi
