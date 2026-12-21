# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata: { name: default, namespace: ckne-10 }
spec: { mtls: { mode: STRICT } }
---
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata: { name: api, namespace: ckne-10 }
spec:
  selector: { matchLabels: { app: api } }
  action: ALLOW
  rules:
    - from: [{ source: { principals: [cluster.local/ns/ckne-10/sa/client] } }]
      to: [{ operation: { methods: [GET], paths: [/hostname] } }]
YAML
# PeerAuthentication is authentication: legacy has no certificate, so its connection is reset.
# AuthorizationPolicy is authorization: intruder proves who it is, and is refused with a 403.
