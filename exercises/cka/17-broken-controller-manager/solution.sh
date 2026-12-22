# shellcheck shell=bash
kubectl -n kube-system get pods   # kube-controller-manager is missing or failing
on_node "$CP_NODE" sh -c 'crictl ps -a | grep controller; grep -n "kube-controller\|ca\." /etc/kubernetes/manifests/kube-controller-manager.yaml'
# Two mistakes: the command name, and the CA key file name.
on_node "$CP_NODE" sed -i 's|- kube-controller-manger$|- kube-controller-manager|; s|/etc/kubernetes/pki/ca.pem|/etc/kubernetes/pki/ca.key|' /etc/kubernetes/manifests/kube-controller-manager.yaml
sleep 10
retry 180 kubectl -n kube-system wait --for=condition=Ready "pod/kube-controller-manager-$CP_NODE" --timeout=20s
kubectl -n cka-17 rollout status deploy/web --timeout=120s
