# shellcheck shell=bash
kubectl -n ckad-02 patch deploy api --patch-file /dev/stdin <<'YAML'
spec:
  template:
    spec:
      containers:
        - name: web
          readinessProbe: { httpGet: { path: /healthz, port: 8080 }, periodSeconds: 5 }
          livenessProbe: { httpGet: { path: /healthz, port: 8080 }, initialDelaySeconds: 10 }
          resources:
            requests: { cpu: 50m, memory: 32Mi }
            limits: { memory: 64Mi }
YAML
kubectl -n ckad-02 rollout status deploy/api --timeout=120s
