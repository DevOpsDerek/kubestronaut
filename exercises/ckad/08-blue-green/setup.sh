# shellcheck shell=bash
new_ns ckad-08
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: web-blue, namespace: ckad-08 }
spec:
  replicas: 2
  selector: { matchLabels: { app: web, version: blue } }
  template:
    metadata: { labels: { app: web, version: blue } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: registry.k8s.io/e2e-test-images/agnhost:2.53
          args: [netexec, --http-port=8080]
---
apiVersion: v1
kind: Service
metadata: { name: web, namespace: ckad-08 }
spec:
  selector: { app: web, version: blue }
  ports: [{ port: 80, targetPort: 8080 }]
YAML
kubectl -n ckad-08 wait --for=condition=Available deploy --all --timeout=120s
