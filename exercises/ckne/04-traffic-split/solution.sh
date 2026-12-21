# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: { name: split, namespace: ckne-04 }
spec:
  parentRefs: [{ name: traefik-gateway, namespace: traefik }]
  hostnames: [split.example.com]
  rules:
    - matches: [{ headers: [{ name: x-beta, value: "true" }] }]
      backendRefs: [{ name: v2, port: 80 }]
    - backendRefs:
        - { name: v1, port: 80, weight: 90 }
        - { name: v2, port: 80, weight: 10 }
YAML
sleep 5
