# shellcheck shell=bash
new_ns ckad-15
d="$ROOT/work/ckad-15/shop"; rm -rf "$ROOT/work/ckad-15"; mkdir -p "$d/templates"
printf 'apiVersion: v2\nname: shop\nversion: 0.1.0\n' >"$d/Chart.yaml"
printf 'replicas: 2\ntag: "2.53"\n' >"$d/values.yaml"
cat >"$d/templates/deployment.yaml" <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: shop }
spec:
  replicas: {{ .Values.replicas }}
  selector: { matchLabels: { app: shop } }
  template:
    metadata: { labels: { app: shop } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: registry.k8s.io/e2e-test-images/agnhost:{{ .Values.tag }}
          args: [netexec, --http-port=8080]
YAML
helm install shop "$d" -n ckad-15 --wait --timeout 2m
helm upgrade shop "$d" -n ckad-15 --set replicas=3 --wait --timeout 2m
helm upgrade shop "$d" -n ckad-15 --reuse-values --set tag=2.99-hotfix
rm -rf "$ROOT/work/ckad-15"
