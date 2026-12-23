# shellcheck shell=bash
# The newest 1.37 package that the node's repository offers, once it points at v1.37.
pkg=$(docker exec "$KADM_CP" sh -c "apt-cache madison kubeadm | awk '\$3 ~ /^1[.]37[.]/ {print \$3; exit}'")
want=v${pkg%-*}
image() { kadm_kubectl -n kube-system get pod "$1-$KADM_CP" -o jsonpath='{.spec.containers[0].image}'; }
kubelet_version() { kadm_kubectl get node "$1" -o jsonpath='{.status.nodeInfo.kubeletVersion}'; }
packages() {
  docker exec "$KADM_CP" sh -c 'for p in kubeadm kubelet kubectl; do
    echo "$p $(dpkg-query -W -f="\${Version}" "$p") $(apt-mark showhold "$p" | sed "s/.*/held/")"; done'
}
schedulable() { kadm_kubectl get node "$KADM_CP" >/dev/null && [[ -z $(kadm_kubectl get node "$KADM_CP" -o jsonpath='{.spec.unschedulable}') ]]; }
ok "the package repository on kubeadm-cp offers 1.37 releases" test -n "$pkg"
eq "the API server runs the newest 1.37 release" "registry.k8s.io/kube-apiserver:$want" image kube-apiserver
eq "so does the controller manager" "registry.k8s.io/kube-controller-manager:$want" image kube-controller-manager
eq "so does the scheduler" "registry.k8s.io/kube-scheduler:$want" image kube-scheduler
eq "the kubelet on kubeadm-cp is upgraded" "$want" kubelet_version "$KADM_CP"
eq "kubeadm, kubelet and kubectl are at that version, and held" \
  "$(printf 'kubeadm %s held\nkubelet %s held\nkubectl %s held' "$pkg" "$pkg" "$pkg")" packages
ok "kubeadm-cp accepts Pods again" schedulable
worker_minor() { kubelet_version "$KADM_WORKER" | cut -d. -f1,2; }
eq "kubeadm-worker is still on 1.36" v1.36 worker_minor
finish
