# shellcheck shell=bash
new_ns ckad-18
d="$ROOT/work/ckad-18"; rm -rf "$d"; mkdir -p "$d"
kubectl apply -n ckad-18 -f - >/dev/null <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: web }
spec:
  replicas: 2
  selector: { matchLabels: { app: web } }
  template:
    metadata: { labels: { app: web } }
    spec:
      containers:
        - { name: web, image: nginx:1.27, resources: { limits: { memory: 64Mi } } }
---
apiVersion: apps/v1
kind: Deployment
metadata: { name: api }
spec:
  replicas: 1
  selector: { matchLabels: { app: api } }
  template:
    metadata: { labels: { app: api } }
    spec:
      containers:
        - name: api
          image: registry.k8s.io/e2e-test-images/agnhost:2.53
          args: [netexec, --http-port=8080]
          resources: { limits: { memory: 64Mi } }
---
# Holds about 96 MiB in a memory-backed volume, which counts as the container's memory.
apiVersion: apps/v1
kind: Deployment
metadata: { name: cache }
spec:
  replicas: 1
  selector: { matchLabels: { app: cache } }
  template:
    metadata: { labels: { app: cache } }
    spec:
      containers:
        - name: cache
          image: busybox:1.37
          command: [sh, -c, 'dd if=/dev/zero of=/data/fill bs=1M count=96 2>/dev/null; echo cache warm; sleep 3600']
          resources: { limits: { memory: 256Mi } }
          volumeMounts: [{ name: data, mountPath: /data }]
      volumes:
        - { name: data, emptyDir: { medium: Memory, sizeLimit: 128Mi } }
---
apiVersion: apps/v1
kind: Deployment
metadata: { name: worker }
spec:
  replicas: 1
  selector: { matchLabels: { app: worker } }
  template:
    metadata: { labels: { app: worker } }
    spec:
      containers:
        - name: worker
          image: busybox:1.37
          command: [sh, -c, 'echo connecting to queue at queue.ckad-18:5672; sleep 2; echo "error: queue unreachable after 3 attempts" >&2; exit 1']
          resources: { limits: { memory: 32Mi } }
YAML
kubectl -n ckad-18 wait --for=condition=Available deploy/web deploy/api deploy/cache --timeout=180s >/dev/null
# Wait for the worker's first crash, so that it has a restart count and a previous log.
restarted() { [ "$(kubectl -n ckad-18 get pods -l app=worker -o jsonpath='{.items[0].status.containerStatuses[0].restartCount}')" -ge 1 ] 2>/dev/null; }
retry 120 restarted
