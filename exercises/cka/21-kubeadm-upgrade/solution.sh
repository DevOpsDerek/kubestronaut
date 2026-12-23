# shellcheck shell=bash
# On kubeadm-cp (./lab node kubeadm-cp). kubeadm first: point the repository at the new minor version.
docker exec -i "$KADM_CP" bash <<'NODE'
set -euo pipefail
sed -i 's|/v1.36/|/v1.37/|' /etc/apt/sources.list.d/kubernetes.list
apt-get update -q >/dev/null
v=$(apt-cache madison kubeadm | awk 'NR == 1 {print $3}')     # the newest 1.37 package, such as 1.37.4-1.1
apt-mark unhold kubeadm && apt-get install -y -q kubeadm="$v" </dev/null >/dev/null && apt-mark hold kubeadm
kubeadm upgrade plan
kubeadm upgrade apply "v${v%-*}" -y >/dev/null                 # the control plane: 2 to 3 minutes
# Then this node's kubelet and kubectl, with the node drained.
kubectl drain kubeadm-cp --ignore-daemonsets
apt-mark unhold kubelet kubectl && apt-get install -y -q kubelet="$v" kubectl="$v" </dev/null >/dev/null && apt-mark hold kubelet kubectl
systemctl daemon-reload && systemctl restart kubelet
NODE
# The API server restarts with the new kubelet: wait for it, then let Pods back on.
upgraded() { [[ $(kadm_kubectl get node "$KADM_CP" -o jsonpath='{.status.nodeInfo.kubeletVersion}' 2>/dev/null) == v1.37.* ]]; }
retry 180 upgraded
retry 60 kadm_kubectl uncordon "$KADM_CP"
