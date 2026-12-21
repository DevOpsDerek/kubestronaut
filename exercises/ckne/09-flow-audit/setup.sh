# shellcheck shell=bash
new_ns ckne-09
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: api, namespace: ckne-09 }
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
metadata: { name: api, namespace: ckne-09 }
spec:
  selector: { app: api }
  ports: [{ port: 80, targetPort: 8080 }]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: api, namespace: ckne-09 }
spec:
  podSelector: { matchLabels: { app: api } }
  ingress: [{ from: [{ podSelector: { matchLabels: { team: core } } }] }]
YAML
for p in red green blue; do
  team=core; if [[ $p == green ]]; then team=c0re; fi
  kubectl -n ckne-09 apply -f - <<YAML
apiVersion: v1
kind: Pod
metadata: { name: $p, labels: { team: $team } }
spec:
  terminationGracePeriodSeconds: 1
  containers: [{ name: c, image: "busybox:1.37", command: [sh, -c, "while true; do wget -qO- -T 2 http://api/hostname >/dev/null 2>&1; sleep 2; done"] }]
YAML
done
kubectl -n ckne-09 wait --for=condition=Available deploy --all --timeout=120s
kubectl -n ckne-09 wait --for=condition=Ready pod --all --timeout=120s
