# shellcheck shell=bash
new_ns cka-04
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: shop, namespace: cka-04 }
spec:
  replicas: 1
  selector: { matchLabels: { app: shop } }
  template:
    metadata: { labels: { app: shop } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: traefik/whoami:v1.11
          args: [--port=8080] # answers any path with its own host name
---
apiVersion: v1
kind: Service
metadata: { name: shop, namespace: cka-04 }
spec:
  selector: { app: shop }
  ports: [{ port: 80, targetPort: 8080 }]
---
apiVersion: apps/v1
kind: Deployment
metadata: { name: cart, namespace: cka-04 }
spec:
  replicas: 1
  selector: { matchLabels: { app: cart } }
  template:
    metadata: { labels: { app: cart } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: traefik/whoami:v1.11
          args: [--port=8080] # answers any path with its own host name
---
apiVersion: v1
kind: Service
metadata: { name: cart, namespace: cka-04 }
spec:
  selector: { app: cart }
  ports: [{ port: 80, targetPort: 8080 }]
YAML
kubectl -n cka-04 wait --for=condition=Available deploy --all --timeout=120s
