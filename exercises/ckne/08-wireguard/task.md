title: Encrypt pod traffic between nodes
domain: Network Security and Policy
minutes: 12
targets: local aks
namespace: ckne-08
needs: cilium
disruptive: yes
---
# Encrypt pod traffic between nodes

Turn on transparent WireGuard encryption for all pod-to-pod traffic between nodes, by upgrading the
`cilium` Helm release in `kube-system`. Keep its version and its other settings.

Verify it on the agents: `kubectl -n kube-system exec ds/cilium -- cilium-dbg encrypt status`
