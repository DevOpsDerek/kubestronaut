title: Weighted and header-based routing
domain: Service Networking and DNS
minutes: 10
targets: local aks
namespace: ckne-04
---
# Weighted and header-based routing

Services `v1` and `v2` run in namespace `ckne-04`. Create an HTTPRoute `split` on the Gateway `traefik-gateway`
(namespace `traefik`) for host `split.example.com`:

- requests with the header `x-beta: true` always go to `v2`
- all other requests are split 90% to `v1` and 10% to `v2`
