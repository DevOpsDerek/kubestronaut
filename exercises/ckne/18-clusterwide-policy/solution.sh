# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: cilium.io/v2
kind: CiliumClusterwideNetworkPolicy
metadata: { name: no-dev-to-prod }
spec:
  endpointSelector:
    matchLabels: { io.cilium.k8s.namespace.labels.env: prod }
  # A deny-only policy must not switch the prod Pods to "deny everything not allowed".
  enableDefaultDeny: { ingress: false, egress: false }
  ingressDeny:
    - fromEndpoints:
        - matchLabels: { io.cilium.k8s.namespace.labels.env: dev }
YAML
sleep 5
