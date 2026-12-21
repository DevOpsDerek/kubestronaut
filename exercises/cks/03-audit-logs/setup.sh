# shellcheck shell=bash
new_ns cks-03
on_node "$CP_NODE" cp -n /etc/kubernetes/manifests/kube-apiserver.yaml /etc/kubernetes/kube-apiserver.yaml.cks03
kubectl -n cks-03 create secret generic watched --from-literal=a=b
