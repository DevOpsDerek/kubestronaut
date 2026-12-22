# shellcheck shell=bash
new_ns ckne-10
addon_istio
kubectl label ns ckne-10 istio-injection=enabled --overwrite
# istiod can be ready a moment before the API server is able to reach its webhook.
retry 60 kubectl -n ckne-10 run probe --image=registry.k8s.io/pause:3.10 --dry-run=server
kubectl -n ckne-10 create serviceaccount client
kubectl -n ckne-10 create serviceaccount intruder
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: api, namespace: ckne-10 }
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
metadata: { name: api, namespace: ckne-10 }
spec:
  selector: { app: api }
  ports: [{ name: http, port: 80, targetPort: 8080 }]
YAML
for p in client intruder legacy; do
  sa=$p inject=true
  if [[ $p == legacy ]]; then sa=default inject=false; fi
  kubectl apply -f - <<YAML
apiVersion: v1
kind: Pod
metadata: { name: $p, namespace: ckne-10, labels: { app: $p, sidecar.istio.io/inject: "$inject" } }
spec:
  serviceAccountName: $sa
  terminationGracePeriodSeconds: 1
  containers: [{ name: c, image: "registry.k8s.io/e2e-test-images/agnhost:2.53", args: [pause] }]
YAML
done
kubectl -n ckne-10 wait --for=condition=Available deploy --all --timeout=180s
kubectl -n ckne-10 wait --for=condition=Ready pod/client pod/intruder pod/legacy --timeout=180s
# Wait until every sidecar has been sent the routes to api. On a busy cluster istiod can take a minute or two,
# and starting before then gives confusing results.
reachable() { [[ $(kubectl -n ckne-10 exec "$1" -c c -- curl -s -m 4 -o /dev/null -w '%{http_code}' http://api/hostname) == 200 ]]; }
for p in client intruder legacy; do retry 240 reachable "$p"; done
