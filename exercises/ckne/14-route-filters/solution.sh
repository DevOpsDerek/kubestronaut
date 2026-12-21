# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata: { name: api, namespace: ckne-14 }
spec:
  parentRefs: [{ name: traefik-gateway, namespace: traefik }]
  hostnames: [filters.example.com]
  rules:
    - matches: [{ path: { type: PathPrefix, value: /v1 } }]
      filters:
        - type: URLRewrite
          urlRewrite: { path: { type: ReplacePrefixMatch, replacePrefixMatch: / } }
        - type: RequestHeaderModifier
          requestHeaderModifier: { set: [{ name: x-from, value: gateway }] }
      backendRefs: [{ name: api, port: 80 }]
    - matches: [{ path: { type: Exact, value: /old } }]
      filters:
        - type: RequestRedirect
          requestRedirect: { statusCode: 301, path: { type: ReplaceFullPath, replaceFullPath: /v1/ } }
YAML
sleep 5
