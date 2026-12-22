# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: { name: shop, namespace: ckne-21 }
spec:
  parentRefs: [{ name: traefik-gateway, namespace: traefik, sectionName: web }]
  hostnames: [shop.ckne21.lab]
  rules:
    - matches:
        - headers: [{ name: x-canary, value: always }]
        - path: { type: PathPrefix, value: /beta }
      backendRefs: [{ name: v2, port: 80 }]
    - backendRefs: [{ name: v1, port: 80 }]
YAML
