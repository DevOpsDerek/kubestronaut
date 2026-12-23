# shellcheck shell=bash
# The Pod CIDR kubeadm was given is in its ConfigMap (each node's share of it is in the node's spec.podCIDR).
cidr=$(kadm_kubectl -n kube-system get configmap kubeadm-config -o jsonpath='{.data.ClusterConfiguration}' |
  awk '/podSubnet:/ { print $2 }')
echo "the cluster's Pod CIDR is $cidr"
# Flannel's manifest assumes 10.244.0.0/16, in the net-conf.json of its ConfigMap. Applied unchanged here, flanneld
# exits with: subnet "10.244.0.0/16" specified in the flannel net config doesn't contain "10.32.1.0/24" PodCIDR of
# the "kubeadm-worker" node. So download it, change the network, then apply it.
docker exec "$KADM_CP" sh -ec "
  curl -fsSLo /root/kube-flannel.yml https://github.com/flannel-io/flannel/releases/download/v0.29.0/kube-flannel.yml
  sed -i 's|\"Network\": \"10.244.0.0/16\"|\"Network\": \"$cidr\"|' /root/kube-flannel.yml
  grep '\"Network\"' /root/kube-flannel.yml
  kubectl apply -f /root/kube-flannel.yml"
kadm_kubectl -n kube-flannel rollout status daemonset/kube-flannel-ds --timeout=180s
kadm_kubectl wait --for=condition=Ready nodes --all --timeout=180s
kadm_kubectl -n kube-system rollout status deployment/coredns --timeout=180s
