# shellcheck shell=bash
if on_node "$WORKER_NODE" test -f /var/lib/kubelet/config.yaml.cks11; then
  on_node "$WORKER_NODE" sh -c 'mv /var/lib/kubelet/config.yaml.cks11 /var/lib/kubelet/config.yaml && systemctl restart kubelet'
  sleep 5
  kubectl wait --for=condition=Ready "node/$WORKER_NODE" --timeout=120s >/dev/null
fi
