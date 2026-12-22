# shellcheck shell=bash
new_ns ckne-16
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: web, namespace: ckne-16 }
spec:
  replicas: 3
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
metadata: { name: web, namespace: ckne-16 }
spec:
  selector: { app: web }
  ports: [{ port: 80, targetPort: 8080 }]
---
apiVersion: v1
kind: Service
metadata: { name: edge, namespace: ckne-16 }
spec:
  type: NodePort
  selector: { app: web }
  ports: [{ port: 80, targetPort: 8080, nodePort: 30816 }]
---
apiVersion: v1
kind: Pod
metadata: { name: client, namespace: ckne-16 }
spec:
  terminationGracePeriodSeconds: 1
  containers: [{ name: c, image: "busybox:1.37", command: [sleep, "3600"] }]
YAML
kubectl -n ckne-16 wait --for=condition=Available deploy/web --timeout=120s
kubectl -n ckne-16 wait --for=condition=Ready pod/client --timeout=120s
