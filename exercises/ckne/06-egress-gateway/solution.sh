# shellcheck shell=bash
ip=$(kubectl -n ckne-06 get cm external -o jsonpath='{.data.ip}')
kubectl apply -f - <<YAML
apiVersion: cilium.io/v2
kind: CiliumEgressGatewayPolicy
metadata: { name: ckne-06 }
spec:
  selectors:
    - podSelector: { matchLabels: { io.kubernetes.pod.namespace: ckne-06 } }
  destinationCIDRs: ["$ip/32"]
  egressGateway:
    nodeSelector: { matchLabels: { kubernetes.io/hostname: kubestronaut-worker2 } }
YAML
sleep 5
