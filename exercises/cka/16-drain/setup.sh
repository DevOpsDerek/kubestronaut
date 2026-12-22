# shellcheck shell=bash
new_ns cka-16
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: shop, namespace: cka-16 }
spec:
  replicas: 3
  selector: { matchLabels: { app: shop } }
  template:
    metadata: { labels: { app: shop } }
    spec:
      terminationGracePeriodSeconds: 1
      containers: [{ name: web, image: "registry.k8s.io/pause:3.10" }]
---
apiVersion: policy/v1
kind: PodDisruptionBudget
metadata: { name: shop, namespace: cka-16 }
spec:
  minAvailable: 2
  selector: { matchLabels: { app: shop } }
---
apiVersion: v1
kind: Pod
metadata: { name: scratch, namespace: cka-16 }
spec:
  nodeName: kubestronaut-worker2
  terminationGracePeriodSeconds: 1
  containers: [{ name: c, image: "registry.k8s.io/pause:3.10" }]
  volumes: [{ name: tmp, emptyDir: {} }]
YAML
kubectl -n cka-16 wait --for=condition=Available deploy/shop --timeout=120s
