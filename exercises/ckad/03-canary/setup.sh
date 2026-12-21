# shellcheck shell=bash
new_ns ckad-03
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: web, namespace: ckad-03 }
spec:
  replicas: 4
  selector: { matchLabels: { app: web, track: stable } }
  template:
    metadata: { labels: { app: web, track: stable } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: registry.k8s.io/e2e-test-images/agnhost:2.53
          args: [netexec, --http-port=8080]
---
apiVersion: v1
kind: Service
metadata: { name: web, namespace: ckad-03 }
spec:
  selector: { app: web }
  ports: [{ port: 80, targetPort: 8080 }]
YAML
kubectl -n ckad-03 wait --for=condition=Available deploy --all --timeout=120s
