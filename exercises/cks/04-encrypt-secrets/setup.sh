# shellcheck shell=bash
new_ns cks-04
on_node "$CP_NODE" cp -n /etc/kubernetes/manifests/kube-apiserver.yaml /etc/kubernetes/kube-apiserver.yaml.cks04
kubectl -n cks-04 create secret generic old --from-literal=password=plaintext
