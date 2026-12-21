# shellcheck shell=bash
new_ns cks-06
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: web, namespace: cks-06 }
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
metadata: { name: web, namespace: cks-06 }
spec:
  selector: { app: web }
  ports: [{ port: 80, targetPort: 8080 }]
YAML
kubectl -n cks-06 wait --for=condition=Available deploy --all --timeout=120s
