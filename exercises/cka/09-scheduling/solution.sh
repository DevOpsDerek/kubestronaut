# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: spread, namespace: cka-09 }
spec:
  replicas: 2
  selector: { matchLabels: { app: spread } }
  template:
    metadata: { labels: { app: spread } }
    spec:
      nodeSelector: { kubernetes.io/os: linux }
      tolerations: [{ key: dedicated, operator: Equal, value: infra, effect: NoSchedule }]
      affinity:
        podAntiAffinity:
          requiredDuringSchedulingIgnoredDuringExecution:
            - labelSelector: { matchLabels: { app: spread } }
              topologyKey: kubernetes.io/hostname
      containers: [{ name: c, image: "registry.k8s.io/pause:3.10" }]
YAML
kubectl -n cka-09 wait --for=condition=Available deploy --all --timeout=120s
