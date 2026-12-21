# shellcheck shell=bash
new_ns ckad-09
mkdir -p "$ROOT/work/ckad-09"
cat >"$ROOT/work/ckad-09/app.yaml" <<'YAML'
apiVersion: batch/v1beta1
kind: CronJob
metadata: { name: tidy, namespace: ckad-09 }
spec:
  schedule: "0 3 * * *"
  jobTemplate:
    spec:
      template:
        spec:
          restartPolicy: Never
          containers: [{ name: tidy, image: "busybox:1.37", command: [echo, tidy] }]
---
apiVersion: networking.k8s.io/v1beta1
kind: Ingress
metadata: { name: web, namespace: ckad-09 }
spec:
  ingressClassName: traefik
  rules:
    - host: old.example.com
      http:
        paths:
          - path: /
            backend: { serviceName: web, servicePort: 80 }
YAML
