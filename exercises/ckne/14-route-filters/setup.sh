# shellcheck shell=bash
new_ns ckne-14
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: api, namespace: ckne-14 }
spec:
  replicas: 1
  selector: { matchLabels: { app: api } }
  template:
    metadata: { labels: { app: api } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: traefik/whoami:v1.11
          args: [--port=8080]
---
apiVersion: v1
kind: Service
metadata: { name: api, namespace: ckne-14 }
spec:
  selector: { app: api }
  ports: [{ port: 80, targetPort: 8080 }]
YAML
kubectl -n ckne-14 wait --for=condition=Available deploy --all --timeout=120s
