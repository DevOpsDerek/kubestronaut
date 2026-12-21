title: Find dropped traffic with Hubble
domain: Observability
minutes: 10
targets: local aks
namespace: ckne-09
needs: cilium
---
# Find dropped traffic with Hubble

Three Pods in namespace `ckne-09` (`red`, `green` and `blue`) keep calling Service `api`. One of them is being
blocked by a network policy.

Use Hubble to find out which, from flow data rather than from the policies or the Pods' logs. Save the name:
`kubectl -n ckne-09 create configmap answer --from-literal=pod=<name>`

Hint: `hubble` is inside each Cilium agent, and each agent only sees flows on its own node. For the whole
cluster, port-forward `svc/hubble-relay` and use the `hubble` CLI.
