# shellcheck shell=bash
eq "kubeadm-worker is a Ready node of the cluster" True kadm_kubectl get node "$KADM_WORKER" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}'
# shellcheck disable=SC2016 # expanded on the node
ok "it joined with kubeadm, as a worker" docker exec "$KADM_WORKER" sh -c '[ -f /etc/kubernetes/kubelet.conf ] && [ -z "$(ls /etc/kubernetes/manifests)" ]'
eq "it has the worker role label" "node/$KADM_WORKER" kadm_kubectl get nodes -l node-role.kubernetes.io/worker -o name
finish
