# shellcheck shell=bash
tmp=$(mktemp -d)
self_signed tls.example.com "$tmp" # openssl req -x509 ..., see exercise cks-06
kubectl -n ckne-03 create secret tls web-tls --cert="$tmp/tls.crt" --key="$tmp/tls.key"
rm -rf "$tmp"
kubectl apply -f - <<'YAML'
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata: { name: edge, namespace: ckne-03 }
spec:
  gatewayClassName: traefik
  listeners:
    - name: https
      protocol: HTTPS
      port: 8443
      hostname: tls.example.com
      tls: { mode: Terminate, certificateRefs: [{ name: web-tls }] }
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: { name: web, namespace: ckne-03 }
spec:
  parentRefs: [{ name: edge }]
  hostnames: [tls.example.com]
  rules: [{ backendRefs: [{ name: web, port: 80 }] }]
YAML
kubectl -n ckne-03 wait --for=condition=Programmed gateway/edge --timeout=60s
sleep 5
