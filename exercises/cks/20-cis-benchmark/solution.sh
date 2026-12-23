# shellcheck shell=bash
# On the control plane node (./lab node kubestronaut-control-plane). The failures, each with how to fix it:
#   kube-bench run --targets master,etcd --check 1.1.13,1.2.6,1.2.7,1.2.8,1.2.15,1.3.2,1.4.1,2.2
on_node "$CP_NODE" kube-bench run --targets master,etcd --check 1.1.13,1.2.6,1.2.7,1.2.8,1.2.15,1.3.2,1.4.1,2.2 --nosummary
# Edit the static Pod manifests in /etc/kubernetes/manifests (vim works too); the kubelet restarts what changes.
# shellcheck disable=SC2016 # expanded on the node
on_node "$CP_NODE" sh -c '
  cd /etc/kubernetes/manifests
  chmod 600 /etc/kubernetes/admin.conf /etc/kubernetes/super-admin.conf                             # 1.1.13
  sed -i "s/--authorization-mode=AlwaysAllow/--authorization-mode=Node,RBAC/" kube-apiserver.yaml      # 1.2.6-1.2.8
  sed -i "s/^    - kube-apiserver$/&\n    - --profiling=false/" kube-apiserver.yaml                     # 1.2.15
  sed -i "s/^    - kube-controller-manager$/&\n    - --profiling=false/" kube-controller-manager.yaml    # 1.3.2
  sed -i "s/^    - kube-scheduler$/&\n    - --profiling=false/" kube-scheduler.yaml                     # 1.4.1
  sed -i "s/- --client-cert-auth=false/- --client-cert-auth=true/" etcd.yaml                          # 2.2
'
# kube-bench reads the running processes, so wait until every component has restarted with its new flags.
wait_api
fixed() {
  [[ $(on_node "$CP_NODE" kube-bench run --targets master,etcd --check 1.1.13,1.2.6,1.2.7,1.2.8,1.2.15,1.3.2,1.4.1,2.2 \
    --noremediations --nosummary --nototals 2>/dev/null | grep -c '^\[PASS\]') == 8 ]]
}
retry 180 fixed
kubectl -n kube-system wait --for=condition=Ready pod -l tier=control-plane --timeout=180s
