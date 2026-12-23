title: Announce a Service to the network with BGP
domain: Advanced Traffic Management
minutes: 15
targets: local
namespace: ckne-22
needs: cilium
---
# Announce a Service to the network with BGP

A router sits on the nodes' network, outside the cluster. It runs BGP as AS 65000 and accepts sessions from AS
65001. Its address is in the ConfigMap `router` in namespace `ckne-22`.

Service `shop` in `ckne-22` has type `LoadBalancer`, but it has no external address and the router cannot reach it.

1. Make every node peer with the router from AS 65001.
2. Give `shop` an external address from the range `10.99.1.10` to `10.99.1.20`. No other Service may get one, so
   `other` must stay without an address.
3. Announce to the router each node's Pod range and `shop`'s external address.

The router must be able to reach `shop` at its external address on port 80.

To see what the router knows: `./lab router status`, or `docker exec kubestronaut-router vtysh -c 'show ip route bgp'`.
