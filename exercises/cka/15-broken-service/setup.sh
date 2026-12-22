# shellcheck shell=bash
new_ns cka-15
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: api, namespace: cka-15 }
spec:
  replicas: 2
  selector: { matchLabels: { app: api, tier: backend } }
  template:
    metadata: { labels: { app: api, tier: backend } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: api
          image: registry.k8s.io/e2e-test-images/agnhost:2.53
          args: [netexec, --http-port=8080]
          ports: [{ name: http, containerPort: 8080 }]
---
apiVersion: v1
kind: Service
metadata: { name: api, namespace: cka-15 }
spec:
  selector: { app: api, tier: frontend }
  ports: [{ port: 80, targetPort: 80 }]
---
apiVersion: v1
kind: Pod
metadata: { name: client, namespace: cka-15 }
spec:
  terminationGracePeriodSeconds: 1
  containers: [{ name: c, image: "busybox:1.37", command: [sleep, "3600"] }]
YAML
kubectl -n cka-15 wait --for=condition=Available deploy/api --timeout=120s
kubectl -n cka-15 wait --for=condition=Ready pod/client --timeout=120s
