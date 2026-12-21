# shellcheck shell=bash
new_ns cks-11
on_node "$WORKER_NODE" cp -n /var/lib/kubelet/config.yaml /var/lib/kubelet/config.yaml.cks11
# shellcheck disable=SC2016 # expands on the node
on_node "$WORKER_NODE" sh -c '
  f=/var/lib/kubelet/config.yaml
  awk "
    /^  anonymous:/ { print; getline; print \"    enabled: true\"; next }
    /^authorization:/ { print; getline; print \"  mode: AlwaysAllow\"; next }
    { print }
    END { print \"readOnlyPort: 10255\" }
  " $f.cks11 >$f
  systemctl restart kubelet'
sleep 5
kubectl wait --for=condition=Ready "node/$WORKER_NODE" --timeout=120s >/dev/null
