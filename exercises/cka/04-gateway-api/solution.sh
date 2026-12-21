# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: { name: shop, namespace: cka-04 }
spec:
  parentRefs: [{ name: traefik-gateway, namespace: traefik }]
  hostnames: [shop.example.com]
  rules:
    - matches: [{ path: { type: PathPrefix, value: /cart } }]
      backendRefs: [{ name: cart, port: 80 }]
    - backendRefs: [{ name: shop, port: 80 }]
YAML
sleep 5
