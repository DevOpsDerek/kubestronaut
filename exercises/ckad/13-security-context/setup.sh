# shellcheck shell=bash
new_ns ckad-13
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: app, namespace: ckad-13 }
spec:
  replicas: 2
  selector: { matchLabels: { app: app } }
  template:
    metadata: { labels: { app: app } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: app
          image: busybox:1.37
          command: [sh, -c, 'while true; do date > /tmp/last; sleep 5; done']
YAML
kubectl -n ckad-13 wait --for=condition=Available deploy/app --timeout=120s
