# shellcheck shell=bash
new_ns ckne-15
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: StatefulSet
metadata: { name: db, namespace: ckne-15 }
spec:
  serviceName: db
  replicas: 3
  podManagementPolicy: Parallel
  selector: { matchLabels: { app: db } }
  template:
    metadata: { labels: { app: db } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: db
          image: registry.k8s.io/e2e-test-images/agnhost:2.53
          args: [netexec, --http-port=5432]
          ports: [{ name: pg, containerPort: 5432 }]
---
apiVersion: v1
kind: Pod
metadata: { name: client, namespace: ckne-15 }
spec:
  terminationGracePeriodSeconds: 1
  containers: [{ name: c, image: "busybox:1.37", command: [sleep, "3600"] }]
YAML
kubectl -n ckne-15 rollout status sts/db --timeout=180s
kubectl -n ckne-15 wait --for=condition=Ready pod/client --timeout=120s
