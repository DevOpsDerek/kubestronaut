# shellcheck shell=bash
new_ns cks-12
kubectl apply -f - >/dev/null <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: untrusted, namespace: cks-12 }
spec:
  replicas: 2
  selector: { matchLabels: { app: untrusted } }
  template:
    metadata: { labels: { app: untrusted } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: app
          image: busybox:1.37
          command: [sleep, "86400"]
YAML
kubectl -n cks-12 rollout status deploy/untrusted --timeout=120s >/dev/null
