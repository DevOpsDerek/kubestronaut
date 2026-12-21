# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata: { name: api, namespace: ckne-05 }
spec:
  endpointSelector: { matchLabels: { app: api } }
  ingress:
    - fromEndpoints: [{ matchLabels: { app: client } }]
      toPorts:
        - ports: [{ port: "8080", protocol: TCP }]
          rules: { http: [{ method: GET, path: /hostname }] }
YAML
sleep 5
# L3/L4 rules drop packets in eBPF, so the client sees a timeout. L7 rules are
# enforced by a proxy (Envoy) that has already accepted the connection, so it can answer 403.
