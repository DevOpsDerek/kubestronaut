# shellcheck shell=bash
kubectl -n kube-system get pods   # kube-controller-manager is missing or failing
on_node "$CP_NODE" sh -c 'crictl ps -a | grep controller; grep -n "kube-controller\|ca\." /etc/kubernetes/manifests/kube-controller-manager.yaml'
# Two mistakes: the command name, and the CA key file name.
on_node "$CP_NODE" sed -i 's|- kube-controller-manger$|- kube-controller-manager|; s|/etc/kubernetes/pki/ca.pem|/etc/kubernetes/pki/ca.key|' /etc/kubernetes/manifests/kube-controller-manager.yaml
# kubectl get pods can show a stale status for a few seconds after a manifest edit. The process answers
# on the node: curl -k https://127.0.0.1:10257/healthz   (the scheduler also has /readyz, on port 10259)
healthy() { [[ $(on_node "$CP_NODE" curl -sk --max-time 5 https://127.0.0.1:10257/healthz) == ok ]]; }
sleep 5
retry 180 healthy
kubectl -n cka-17 rollout status deploy/web --timeout=120s
