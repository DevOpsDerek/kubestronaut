title: Drain a node for maintenance
domain: Cluster Architecture, Installation & Configuration
minutes: 6
targets: local
namespace: cka-16
disruptive: yes
---
# Drain a node for maintenance

Node `kubestronaut-worker2` needs a kernel update.

1. Safely evict everything from it so that no new Pods are scheduled there. DaemonSet Pods may stay. Pod
   `scratch` in namespace `cka-16` is not managed by any controller and may be lost.
2. Deployment `shop` in `cka-16` must still have all its replicas running afterwards, on other nodes.
3. Leave the node in maintenance (do not bring it back yet).

`./lab reset cka-16` brings the node back afterwards.
