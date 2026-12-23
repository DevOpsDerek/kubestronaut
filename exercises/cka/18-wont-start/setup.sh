# shellcheck shell=bash
new_ns cka-18
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: ConfigMap
metadata: { name: settings, namespace: cka-18 }
data: { mode: fast }
---
apiVersion: v1
kind: Pod
metadata: { name: queue, namespace: cka-18, labels: { app: queue } }
spec:
  terminationGracePeriodSeconds: 1
  containers:
    - name: queue
      image: registry.k8s.io/e2e-test-images/agnhost:2.53
      args: [netexec, --http-port=5672]
---
apiVersion: apps/v1
kind: Deployment
metadata: { name: worker, namespace: cka-18 }
spec:
  replicas: 2
  selector: { matchLabels: { app: worker } }
  template:
    metadata: { labels: { app: worker } }
    spec:
      terminationGracePeriodSeconds: 1
      initContainers:
        - name: wait-for-queue
          image: busybox:1.37
          command: [sh, -c, 'until nc -w 2 queue 5672 </dev/null; do echo waiting for queue; sleep 2; done']
      containers:
        - name: worker
          image: busybox:1.37
          command: [sh, -c, 'echo running in $MODE mode; sleep 3600']
          env:
            - name: MODE
              valueFrom: { configMapKeyRef: { name: settings, key: MODE } }
YAML
kubectl -n cka-18 wait --for=condition=Ready pod/queue --timeout=120s
# Start the task once the workers are stuck in their init container, as the task describes.
waiting() { kubectl -n cka-18 logs deploy/worker -c wait-for-queue 2>/dev/null | grep -q 'waiting for queue'; }
retry 120 waiting
