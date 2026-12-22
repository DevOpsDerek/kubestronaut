# shellcheck shell=bash
new_ns cka-12
d="$ROOT/work/cka-12/webapp"
rm -rf "$ROOT/work/cka-12"; mkdir -p "$d/templates"
cat >"$d/Chart.yaml" <<'YAML'
apiVersion: v2
name: webapp
version: 1.0.0
appVersion: "2.53"
YAML
cat >"$d/values.yaml" <<'YAML'
replicaCount: 1
image: registry.k8s.io/e2e-test-images/agnhost:2.53
service:
  type: ClusterIP
  port: 80
YAML
cat >"$d/templates/deployment.yaml" <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: "{{ .Release.Name }}-webapp" }
spec:
  replicas: {{ .Values.replicaCount }}
  selector: { matchLabels: { app: "{{ .Release.Name }}-webapp" } }
  template:
    metadata: { labels: { app: "{{ .Release.Name }}-webapp" } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: {{ .Values.image }}
          args: [netexec, --http-port=8080]
YAML
cat >"$d/templates/service.yaml" <<'YAML'
apiVersion: v1
kind: Service
metadata: { name: "{{ .Release.Name }}-webapp" }
spec:
  type: {{ .Values.service.type }}
  selector: { app: "{{ .Release.Name }}-webapp" }
  ports: [{ port: {{ .Values.service.port }}, targetPort: 8080 }]
YAML
helm install old "$d" -n cka-12 --wait --timeout 2m
