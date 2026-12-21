title: Egress gateway
domain: Advanced Traffic Management
minutes: 15
targets: local
namespace: ckne-06
needs: cilium
---
# Egress gateway

A server outside the cluster only accepts traffic from one known address. Its IP is in the ConfigMap
`external` in namespace `ckne-06`, and `http://<ip>:8080/clientip` shows the address it sees you coming from.

Write a CiliumEgressGatewayPolicy named `ckne-06` so that traffic from Pods in `ckne-06` to that server always
leaves through node `kubestronaut-worker2`, whichever node the Pod runs on. (`client` runs on
`kubestronaut-worker`.) Other traffic must not be affected.
