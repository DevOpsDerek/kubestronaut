# shellcheck shell=bash
new_ns cks-19
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: frontend, namespace: cks-19 }
spec:
  replicas: 1
  selector: { matchLabels: { app: frontend } }
  template:
    metadata: { labels: { app: frontend } }
    spec:
      terminationGracePeriodSeconds: 1
      initContainers:
        - { name: setup, image: "busybox:1.37", command: [sh, -c, "echo ready"] }
      containers:
        - { name: web, image: "registry.k8s.io/e2e-test-images/agnhost:2.53", args: [netexec, --http-port=8080] }
        - { name: helper, image: "traefik/whoami:v1.11", args: [--port=8081] }
YAML
kubectl -n cks-19 wait --for=condition=Available deploy/frontend --timeout=120s
