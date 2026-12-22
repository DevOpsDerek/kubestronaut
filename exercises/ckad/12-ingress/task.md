title: Route two paths with an Ingress
domain: Services and Networking
minutes: 7
targets: local aks
namespace: ckad-12
---
# Route two paths with an Ingress

Namespace `ckad-12` runs Deployments `shop` and `api`, but nothing exposes them yet.

1. Expose each with a ClusterIP Service of the same name on port **80**. The containers listen on port 8080.
2. Create an Ingress `store` (class `traefik`) for host `store.lab`: path `/api` (Prefix) goes to Service `api`,
   everything else to `shop`.

Test from your machine: `curl -H 'Host: store.lab' http://127.0.0.1:9080/api/orders` (it shows which Pod answered)
(on AKS use the external IP of Service `traefik` in namespace `traefik`).
