# shellcheck shell=bash
new_ns ckad-06
mkdir -p "$ROOT/work/ckad-06/base"
cat >"$ROOT/work/ckad-06/base/kustomization.yaml" <<'YAML'
resources: [web.yaml]
YAML
cat >"$ROOT/work/ckad-06/base/web.yaml" <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: web }
spec:
  replicas: 1
  selector: { matchLabels: { app: web } }
  template:
    metadata: { labels: { app: web } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: registry.k8s.io/e2e-test-images/agnhost:2.53
          args: [netexec, --http-port=8080]
YAML
