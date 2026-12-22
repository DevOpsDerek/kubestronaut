title: Stop kubelets labelling themselves as trusted
domain: Cluster Setup
minutes: 8
targets: local
namespace: cks-18
disruptive: yes
---
# Stop kubelets labelling themselves as trusted

Labels with the prefix `node-restriction.kubernetes.io/` are meant to be set only by administrators: workloads
use them to pick trusted nodes, so a compromised kubelet must not be able to add them. On this cluster the
worker's kubelet has just labelled its own node `node-restriction.kubernetes.io/pool=trusted`.

1. Turn the admission plugin that enforces this back on in the API server
   (`/etc/kubernetes/manifests/kube-apiserver.yaml` on `kubestronaut-control-plane`). Keep the other plugins
   that are listed.
2. Remove that label from `kubestronaut-worker`.

Check from the worker, with its kubelet's own credentials. This must now be refused:

    docker exec kubestronaut-worker kubectl --kubeconfig /etc/kubernetes/kubelet.conf label node kubestronaut-worker node-restriction.kubernetes.io/pool=trusted

(Recent Kubernetes versions also stop a kubelet even reading other nodes. That is the Node authorizer, a
separate control: the admission plugin decides what a kubelet may write.)
