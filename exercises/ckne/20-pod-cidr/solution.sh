# shellcheck shell=bash
kubectl get ciliumnode kubestronaut-worker -o jsonpath='{.spec.ipam.podCIDRs}{"\n"}'
kubectl get node kubestronaut-worker -o jsonpath='{.spec.podCIDR}{"\n"}'   # may differ: Cilium's cluster-pool IPAM ignores it
cidr=$(kubectl get ciliumnode kubestronaut-worker -o jsonpath='{.spec.ipam.podCIDRs[0]}')
mtu=$(kubectl -n ckne-20 exec probe -- cat /sys/class/net/eth0/mtu)
on_node "$WORKER_NODE" ip -d link show type vxlan
dev=$(on_node "$WORKER_NODE" ip -o link show type vxlan | awk -F': ' '{print $2}' | cut -d@ -f1 | head -1)
kubectl -n ckne-20 create configmap answer --from-literal=cidr="$cidr" --from-literal=mtu="$mtu" --from-literal=device="$dev"
