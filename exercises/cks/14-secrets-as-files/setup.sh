# shellcheck shell=bash
new_ns cks-14
kubectl -n cks-14 create secret generic db --from-literal=password=s3cr3t-cks14
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: billing, namespace: cks-14 }
spec:
  replicas: 2
  selector: { matchLabels: { app: billing } }
  template:
    metadata: { labels: { app: billing } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: billing
          image: busybox:1.37
          command: [sleep, "3600"]
          env:
            - name: DB_PASSWORD
              valueFrom: { secretKeyRef: { name: db, key: password } }
YAML
kubectl -n cks-14 wait --for=condition=Available deploy/billing --timeout=120s
