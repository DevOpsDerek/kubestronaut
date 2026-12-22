title: Route by header and path with an HTTPRoute
domain: Advanced Traffic Management
minutes: 8
targets: local aks
namespace: ckne-21
---
# Route by header and path with an HTTPRoute

Namespace `ckne-21` runs two versions of a shop: Services `v1` and `v2` (port 80). Create an HTTPRoute `shop`
attached to Gateway `traefik-gateway` in namespace `traefik` (listener `web`), for host `shop.ckne21.lab`:

- requests with the header `x-canary: always` go to `v2`
- requests whose path starts with `/beta` go to `v2`
- everything else goes to `v1`

Test from your machine:
`curl -H 'Host: shop.ckne21.lab' -H 'x-canary: always' http://127.0.0.1:9080/` (the reply names the Pod).
