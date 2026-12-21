# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: cert-manager.io/v1
kind: Issuer
metadata: { name: selfsigned, namespace: ckne-12 }
spec: { selfSigned: {} }
---
apiVersion: cert-manager.io/v1
kind: Certificate
metadata: { name: web, namespace: ckne-12 }
spec:
  secretName: web-tls
  commonName: auto.example.com
  dnsNames: [auto.example.com]
  issuerRef: { name: selfsigned }
---
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata: { name: edge, namespace: ckne-12 }
spec:
  gatewayClassName: traefik
  listeners:
    - name: https
      protocol: HTTPS
      port: 8443
      hostname: auto.example.com
      tls: { mode: Terminate, certificateRefs: [{ name: web-tls }] }
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: { name: web, namespace: ckne-12 }
spec:
  parentRefs: [{ name: edge }]
  hostnames: [auto.example.com]
  rules: [{ backendRefs: [{ name: web, port: 80 }] }]
YAML
kubectl -n ckne-12 wait --for=condition=Ready certificate/web --timeout=60s
kubectl -n ckne-12 wait --for=condition=Programmed gateway/edge --timeout=60s
sleep 5
# Shorter: annotate the Gateway with cert-manager.io/issuer and cert-manager creates the Certificate itself.
