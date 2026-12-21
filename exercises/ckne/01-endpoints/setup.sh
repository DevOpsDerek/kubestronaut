# shellcheck shell=bash
new_ns ckne-01
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: api, namespace: ckne-01 }
spec:
  replicas: 2
  selector: { matchLabels: { app: api } }
  template:
    metadata: { labels: { app: api } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: registry.k8s.io/e2e-test-images/agnhost:2.53
          args: [netexec, --http-port=8080]
          ports: [{ name: http, containerPort: 8080 }]
          readinessProbe: { httpGet: { path: /healthz, port: 8081 }, periodSeconds: 2 }
---
apiVersion: v1
kind: Service
metadata: { name: api, namespace: ckne-01 }
spec:
  selector: { app: api }
  ports: [{ port: 80, targetPort: web }]
YAML
