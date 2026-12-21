title: Route with the Gateway API
domain: Services & Networking
minutes: 10
targets: local aks
namespace: cka-04
---
# Route with the Gateway API

Services `shop` and `cart` run in namespace `cka-04`. The Gateway `traefik-gateway` in namespace `traefik`
already exists.

Create an HTTPRoute named `shop` in `cka-04` so that, for host `shop.example.com`:

- `/cart` (and anything under it) goes to Service `cart`
- everything else goes to Service `shop`

Try it on the local cluster: `curl -H 'Host: shop.example.com' localhost:9080/cart`
(the applications reply with their own Pod name)
