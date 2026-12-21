# shellcheck shell=bash
new_ns ckne-12
addon_cert-manager
kubectl -n cert-manager rollout status deploy/cert-manager --timeout=120s
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: web, namespace: ckne-12 }
spec:
  replicas: 1
  selector: { matchLabels: { app: web } }
  template:
    metadata: { labels: { app: web } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: registry.k8s.io/e2e-test-images/agnhost:2.53
          args: [netexec, --http-port=8080]
---
apiVersion: v1
kind: Service
metadata: { name: web, namespace: ckne-12 }
spec:
  selector: { app: web }
  ports: [{ port: 80, targetPort: 8080 }]
YAML
kubectl -n ckne-12 wait --for=condition=Available deploy --all --timeout=120s
