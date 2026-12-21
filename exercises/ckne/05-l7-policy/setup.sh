# shellcheck shell=bash
new_ns ckne-05
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: api, namespace: ckne-05 }
spec:
  replicas: 1
  selector: { matchLabels: { app: api } }
  template:
    metadata: { labels: { app: api } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: registry.k8s.io/e2e-test-images/agnhost:2.53
          args: [netexec, --http-port=8080]
---
apiVersion: v1
kind: Service
metadata: { name: api, namespace: ckne-05 }
spec:
  selector: { app: api }
  ports: [{ port: 80, targetPort: 8080 }]
YAML
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: client, namespace: ckne-05, labels: { app: client } }
spec:
  terminationGracePeriodSeconds: 1
  containers: [{ name: c, image: "registry.k8s.io/e2e-test-images/agnhost:2.53", args: [pause] }]
YAML
kubectl -n ckne-05 wait --for=condition=Ready pod/client --timeout=120s
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: intruder, namespace: ckne-05, labels: { app: intruder } }
spec:
  terminationGracePeriodSeconds: 1
  containers: [{ name: c, image: "registry.k8s.io/e2e-test-images/agnhost:2.53", args: [pause] }]
YAML
kubectl -n ckne-05 wait --for=condition=Ready pod/intruder --timeout=120s
kubectl -n ckne-05 wait --for=condition=Available deploy --all --timeout=120s
