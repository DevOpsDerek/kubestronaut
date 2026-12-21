# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: no-metadata, namespace: cks-08 }
spec:
  podSelector: {}
  policyTypes: [Egress]
  egress:
    - to: [{ ipBlock: { cidr: 0.0.0.0/0, except: [169.254.169.254/32] } }]
    - to: [{ namespaceSelector: {} }] # Cilium does not match Pods by ipBlock, so allow them explicitly
YAML
sleep 4
