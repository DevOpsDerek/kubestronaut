# shellcheck shell=bash
for s in shop api; do
  eq "Service $s: port 80 to 8080" "80 8080" kubectl -n ckad-12 get svc "$s" -o jsonpath='{.spec.ports[0].port} {.spec.ports[0].targetPort}'
done
eq "Ingress store uses class traefik and host store.lab" "traefik store.lab" kubectl -n ckad-12 get ingress store -o jsonpath='{.spec.ingressClassName} {.spec.rules[0].host}'
api_ok() { web store.lab /api/orders | grep -q '^Hostname: api-'; }
shop_ok() { web store.lab / | grep -q '^Hostname: shop-'; }
ok "store.lab/api reaches an api Pod" retry 20 api_ok
ok "store.lab/ reaches a shop Pod" retry 20 shop_ok
finish
