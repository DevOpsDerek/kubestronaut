# shellcheck shell=bash
new_ns cka-06
on_node "$WORKER_NODE" sh -c 'cp -n /var/lib/kubelet/config.yaml /var/lib/kubelet/config.yaml.lab; sed -i "s|/etc/kubernetes/pki/ca.crt|/etc/kubernetes/pki/ca-old.crt|" /var/lib/kubelet/config.yaml; systemctl restart kubelet' || true
kubectl wait --for=condition=Ready=Unknown "node/$WORKER_NODE" --timeout=120s
