# shellcheck shell=bash
d="$ROOT/work/cks-17"
cat >"$d/Dockerfile" <<'DOCKER'
FROM ubuntu:24.04
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates && rm -rf /var/lib/apt/lists/*
# The installer is now downloaded, checked and run in a reviewed build step, or vendored into the repo.
COPY app /app
USER 10001
CMD ["/app/run"]
DOCKER
cat >"$d/deploy.yaml" <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: api
  namespace: cks-17
spec:
  replicas: 1
  selector:
    matchLabels: { app: api }
  template:
    metadata:
      labels: { app: api }
    spec:
      terminationGracePeriodSeconds: 1
      securityContext: { runAsNonRoot: true, runAsUser: 10001 }
      containers:
        - name: api
          image: busybox:1.37
          command: [sleep, "3600"]
          securityContext:
            privileged: false
            allowPrivilegeEscalation: false
YAML
kubectl apply -f "$d/deploy.yaml"
kubectl -n cks-17 rollout status deploy/api --timeout=120s
