# shellcheck shell=bash
kubectl -n ckad-07 create quota team --hard=pods=5,requests.cpu=1,requests.memory=1Gi
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: LimitRange
metadata: { name: defaults, namespace: ckad-07 }
spec:
  limits:
    - type: Container
      defaultRequest: { cpu: 100m, memory: 64Mi }
      default: { memory: 128Mi }
YAML
kubectl -n ckad-07 run plain --image=registry.k8s.io/pause:3.10
