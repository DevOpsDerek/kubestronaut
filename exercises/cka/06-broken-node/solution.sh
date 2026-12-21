# shellcheck shell=bash
# On the node: 'systemctl status kubelet' shows it crash-looping, and
# 'journalctl -u kubelet' says it cannot load the client CA file.
on_node "$WORKER_NODE" sed -i 's|ca-old.crt|ca.crt|' /var/lib/kubelet/config.yaml
on_node "$WORKER_NODE" systemctl restart kubelet
kubectl wait --for=condition=Ready "node/$WORKER_NODE" --timeout=120s
