# 6. How a packet gets from one Pod to another node, and out

Exam domain: Core infrastructure and CNI (Pod addressing, routing and encapsulation), Observability.

**Local cluster.** The node steps use `./lab node <name>`; on AKS, use `kubectl debug node/<name> -it
--image=busybox:1.37` and `chroot /host`. AKS's default network setup differs from Cilium in tunnel mode, so the
details there will differ.

Put one Pod on each worker:

```bash
kubectl create namespace walk
kubectl -n walk run a --image=busybox:1.37 --overrides='{"spec":{"nodeName":"kubestronaut-worker"}}' -- sleep 3600
kubectl -n walk run b --image=busybox:1.37 --overrides='{"spec":{"nodeName":"kubestronaut-worker2"}}' -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/a pod/b --timeout=2m
kubectl -n walk get pods -o wide
```

## 1. Where Pod addresses come from

Each node gets a range of Pod addresses (a Pod CIDR), and its Pods get addresses from it. Who hands out the ranges
depends on the CNI's IPAM mode. Here Cilium runs its own (`cluster-pool`), and keeps the real ranges in its
**CiliumNode** objects:

```bash
kubectl -n kube-system get configmap cilium-config -o jsonpath='ipam={.data.ipam} routing={.data.routing-mode} tunnel={.data.tunnel-protocol}{"\n"}'
kubectl get ciliumnodes -o custom-columns='NODE:.metadata.name,POD CIDRS:.spec.ipam.podCIDRs,NODE IP:.spec.addresses[?(@.type=="InternalIP")].ip'
kubectl get nodes -o custom-columns='NODE:.metadata.name,NODE.SPEC.PODCIDR:.spec.podCIDR'
```

Compare the two tables. The Node objects also have a `podCIDR`, set by the controller manager, and they need not match.
Cilium in `cluster-pool` mode ignores it, so **trust the CNI's own view** (here the CiliumNode). In `kubernetes` IPAM
mode, Cilium would use the Node's `podCIDR` instead.

## 2. Inside the Pod

A Pod has one interface, `eth0`, with a `/32` address and a default route to its node:

```bash
kubectl -n walk exec a -- ip -4 addr show eth0
kubectl -n walk exec a -- ip route
kubectl -n walk exec a -- cat /sys/class/net/eth0/iflink
```

`eth0` is one end of a **veth pair**; the other end is an `lxc...` interface on the node. `iflink` is the interface
number of that other end. Find it on the node (replace `NUMBER` with the number you just printed):

```bash
# on the node: ./lab node kubestronaut-worker
ip -br link | grep -E '^lxc|^cilium'
ip route
ip -d link show cilium_vxlan | grep -o 'vxlan id [0-9]* .*dstport [0-9]*'
```

```text
ip -o link | awk -F': ' '$1 == NUMBER { print $2 }'     # the lxc interface that belongs to Pod a
```

The node has a route to every other node's Pod CIDR via `cilium_host`, but the packets are not routed there by the
kernel: Cilium's eBPF programs on the `lxc` interface pick them up and send them through `cilium_vxlan`, the tunnel.
The routes to other nodes carry a smaller MTU than the Pod's interface: the VXLAN header takes 50 bytes. (On a
normal 1500-byte network, Pods would get 1450.)

## 3. Across the tunnel

Every node keeps a table from each IP to its identity and, for Pods on other nodes, the **tunnel endpoint**: the IP of
the node that has the Pod.

```bash
B=$(kubectl -n walk get pod b -o jsonpath='{.status.podIP}')
kubectl -n kube-system exec ds/cilium -c cilium-agent -- cilium-dbg bpf ipcache list | grep -E "IDENTITY|$B/"
kubectl get node kubestronaut-worker2 -o jsonpath='{.status.addresses[?(@.type=="InternalIP")].address}{"\n"}'
```

So a packet from `a` to `b` is wrapped in a UDP packet (VXLAN, port 8472) from `kubestronaut-worker` to
`kubestronaut-worker2`, unwrapped there, and delivered to `b`'s `lxc` interface. Hubble shows the two halves, one on
each node:

```bash
kubectl -n walk exec a -- ping -c 2 -W 2 "$B"
for node in kubestronaut-worker kubestronaut-worker2; do
  agent=$(kubectl -n kube-system get pods -l k8s-app=cilium --field-selector spec.nodeName="$node" -o name)
  echo "== $node"
  kubectl -n kube-system exec "$agent" -c cilium-agent -- hubble observe --namespace walk --protocol icmp --last 2
done
```

`to-overlay` is the sending node putting the packet into the tunnel; `to-endpoint` is the receiving node handing it to
the Pod. In **native routing** mode there is no tunnel: the network between the nodes must know a route to every Pod
CIDR (cloud route tables, or BGP), and packets keep their Pod addresses on the wire.

## 4. Out of the cluster

Pod addresses mean nothing outside the cluster, so traffic to the internet leaves with the **node's** address. This is
masquerading (source NAT), done here in eBPF:

```bash
kubectl -n walk exec a -- wget -qO /dev/null -T 5 http://example.com && echo "reached example.com"
A=$(kubectl -n walk get pod a -o jsonpath='{.status.podIP}')
agent=$(kubectl -n kube-system get pods -l k8s-app=cilium --field-selector spec.nodeName=kubestronaut-worker -o name)
kubectl -n kube-system exec "$agent" -c cilium-agent -- cilium-dbg status | grep -E 'Routing|Masquerading'
kubectl -n kube-system exec "$agent" -c cilium-agent -- cilium-dbg bpf nat list | grep "$A" | head -n 2
kubectl -n kube-system exec "$agent" -c cilium-agent -- hubble observe --namespace walk --protocol tcp --last 2
```

`XLATE_SRC` shows the Pod's address and port being swapped for the node's. In Hubble the destination is `(world)`,
Cilium's identity for anything outside the cluster, and `to-stack` means the packet was handed to the node's own network
stack to leave through `eth0`.

| You want to know | Look at |
| --- | --- |
| a node's Pod range | the CNI's view (`ciliumnodes`, `.spec.ipam.podCIDRs`); `nodes .spec.podCIDR` only in `kubernetes` IPAM |
| tunnel or native routing | `cilium-dbg status \| grep Routing`, or `routing-mode` in `cilium-config` |
| which node has an IP | `cilium-dbg bpf ipcache list` (`tunnelendpoint`) |
| a Pod's interface on the node | `/sys/class/net/eth0/iflink` in the Pod, then `ip -o link` on the node |
| NAT for traffic leaving the cluster | `cilium-dbg bpf nat list` |

Check yourself:

1. `kubectl get node -o jsonpath='{.spec.podCIDR}'` and the CNI disagree. Which one do the Pods' addresses come from
   here, and why?
2. What does `to-overlay` in a Hubble flow mean?
3. Why do routes to other nodes' Pod CIDRs have a smaller MTU in tunnel mode?
4. A Pod calls an address on the internet. Which source address does the remote server see?

Then practise: `./lab begin ckne-20` (how the CNI addresses and wires Pods) and `./lab begin ckne-08` (encrypt Pod
traffic between nodes).

Clean up: `kubectl delete namespace walk`
