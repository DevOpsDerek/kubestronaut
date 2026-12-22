# shellcheck shell=bash
new_ns cka-17
# The script runs on the node, so $m is meant to expand there, not here.
# shellcheck disable=SC2016
on_node "$CP_NODE" sh -c 'm=/etc/kubernetes/manifests/kube-controller-manager.yaml; cp -n $m /etc/kubernetes/kube-controller-manager.yaml.lab; sed -i "s|- kube-controller-manager$|- kube-controller-manger|; s|/etc/kubernetes/pki/ca.key|/etc/kubernetes/pki/ca.pem|" $m'
gone() { ! on_node "$CP_NODE" pgrep -x kube-controller >/dev/null; }
sleep 5
retry 90 gone
kubectl -n cka-17 create deployment web --image=registry.k8s.io/pause:3.10 --replicas=2
