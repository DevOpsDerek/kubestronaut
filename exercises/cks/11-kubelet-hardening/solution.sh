# shellcheck shell=bash
# The kubelet's configuration is in /var/lib/kubelet/config.yaml (see the --config flag in
# systemctl cat kubelet). Fix the three settings, then restart the kubelet.
# shellcheck disable=SC2016 # expands on the node
on_node "$WORKER_NODE" sh -c '
  f=/var/lib/kubelet/config.yaml
  awk "
    /^  anonymous:/ { print; getline; print \"    enabled: false\"; next }
    /^authorization:/ { print; getline; print \"  mode: Webhook\"; next }
    /^readOnlyPort:/ { print \"readOnlyPort: 0\"; next }
    { print }
  " $f >/tmp/kubelet.yaml && cp /tmp/kubelet.yaml $f
  systemctl restart kubelet'
sleep 5
kubectl wait --for=condition=Ready "node/$WORKER_NODE" --timeout=120s
