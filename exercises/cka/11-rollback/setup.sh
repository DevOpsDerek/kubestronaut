# shellcheck shell=bash
new_ns cka-11
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: shop, namespace: cka-11 }
spec:
  replicas: 3
  selector: { matchLabels: { app: shop } }
  template:
    metadata: { labels: { app: shop } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: registry.k8s.io/e2e-test-images/agnhost:2.53
          args: [netexec, --http-port=8080]
YAML
kubectl -n cka-11 wait --for=condition=Available deploy --all --timeout=120s
kubectl -n cka-11 set image deploy/shop web=registry.k8s.io/e2e-test-images/agnhost:broken
sleep 3
