title: Find how the CNI addresses and wires Pods
domain: Core Infrastructure and CNI
minutes: 8
targets: local
namespace: ckne-20
needs: cilium
---
# Find how the CNI addresses and wires Pods

Answer three questions about this cluster's Pod network, then save the answers:

1. Which Pod CIDR does **Cilium** allocate Pod IPs from on node `kubestronaut-worker`? (Careful: the Node
   object's own `spec.podCIDR` is not necessarily what Cilium uses.)
2. What is the MTU of `eth0` inside Pod `probe` in namespace `ckne-20`?
3. What is the name of the tunnel network device Cilium created on `kubestronaut-worker` for traffic between
   nodes?

    kubectl -n ckne-20 create configmap answer --from-literal=cidr=<cidr> --from-literal=mtu=<mtu> --from-literal=device=<name>

Hints: `kubectl get ciliumnodes`, `ip link` (inside the Pod and on the node:
`docker exec kubestronaut-worker ip -d link`), `cilium-dbg status` in the agent.
