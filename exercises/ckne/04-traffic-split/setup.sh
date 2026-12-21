# shellcheck shell=bash
new_ns ckne-04
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: v1, namespace: ckne-04 }
spec:
  replicas: 1
  selector: { matchLabels: { app: v1 } }
  template:
    metadata: { labels: { app: v1 } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: registry.k8s.io/e2e-test-images/agnhost:2.53
          args: [netexec, --http-port=8080]
---
apiVersion: v1
kind: Service
metadata: { name: v1, namespace: ckne-04 }
spec:
  selector: { app: v1 }
  ports: [{ port: 80, targetPort: 8080 }]
---
apiVersion: apps/v1
kind: Deployment
metadata: { name: v2, namespace: ckne-04 }
spec:
  replicas: 1
  selector: { matchLabels: { app: v2 } }
  template:
    metadata: { labels: { app: v2 } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: registry.k8s.io/e2e-test-images/agnhost:2.53
          args: [netexec, --http-port=8080]
---
apiVersion: v1
kind: Service
metadata: { name: v2, namespace: ckne-04 }
spec:
  selector: { app: v2 }
  ports: [{ port: 80, targetPort: 8080 }]
YAML
kubectl -n ckne-04 wait --for=condition=Available deploy --all --timeout=120s
