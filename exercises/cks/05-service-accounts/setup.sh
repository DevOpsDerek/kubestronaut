# shellcheck shell=bash
new_ns cks-05
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: worker, namespace: cks-05 }
spec:
  replicas: 1
  selector: { matchLabels: { app: worker } }
  template:
    metadata: { labels: { app: worker } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: registry.k8s.io/e2e-test-images/agnhost:2.53
          args: [netexec, --http-port=8080]
YAML
kubectl create clusterrolebinding cks-05-oops --clusterrole=cluster-admin --serviceaccount=cks-05:default
kubectl -n cks-05 wait --for=condition=Available deploy --all --timeout=120s
