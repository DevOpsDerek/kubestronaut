# shellcheck shell=bash
ready() { kadm_kubectl get node "$1" -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}'; }
control_planes() { kadm_kubectl get nodes -l node-role.kubernetes.io/control-plane -o name | LC_ALL=C sort; }
members() { # etcd members that have started and vote: not learners, which a join adds first
  kadm_kubectl -n kube-system exec "etcd-$KADM_CP" -- etcdctl --endpoints=https://127.0.0.1:2379 \
    --cacert=/etc/kubernetes/pki/etcd/ca.crt --cert=/etc/kubernetes/pki/etcd/server.crt \
    --key=/etc/kubernetes/pki/etcd/server.key member list | awk -F', ' '$2 == "started" && $6 == "false" {print $3}' | LC_ALL=C sort
}
eq "kubeadm-cp2 is a Ready node of the cluster" True ready "$KADM_CP2"
eq "kubeadm-cp3 is a Ready node of the cluster" True ready "$KADM_CP3"
eq "all three are control plane nodes" "$(printf 'node/%s\n' "${KADM_HA_NODES[@]}")" control_planes
eq "etcd has three voting members, one on each node" "$(printf '%s\n' "${KADM_HA_NODES[@]}")" members
eq "the load balancer sends connections to all three API servers" "$(printf '%s UP\n' "${KADM_HA_NODES[@]}")" kadm_lb_servers
finish
