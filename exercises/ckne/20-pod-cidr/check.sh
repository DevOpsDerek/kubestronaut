# shellcheck shell=bash
want_cidr=$(kubectl get ciliumnode kubestronaut-worker -o jsonpath='{.spec.ipam.podCIDRs[0]}')
want_mtu=$(kubectl -n ckne-20 exec probe -- cat /sys/class/net/eth0/mtu)
want_dev=$(on_node "$WORKER_NODE" ip -o link show type vxlan | awk -F': ' '{print $2}' | cut -d@ -f1 | head -1)
[[ -n $want_dev ]] || want_dev=$(on_node "$WORKER_NODE" ip -o link show type geneve | awk -F': ' '{print $2}' | cut -d@ -f1 | head -1)
a() { kubectl -n ckne-20 get cm answer -o jsonpath="{.data.$1}"; }
eq "Cilium's Pod CIDR on the worker" "$want_cidr" a cidr
eq "eth0 MTU in probe" "$want_mtu" a mtu
eq "the tunnel device" "$want_dev" a device
finish
