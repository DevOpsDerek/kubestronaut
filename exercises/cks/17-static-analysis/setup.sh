# shellcheck shell=bash
new_ns cks-17
d="$ROOT/work/cks-17"; rm -rf "$d"; mkdir -p "$d"
cat >"$d/Dockerfile" <<'DOCKER'
FROM ubuntu:latest
RUN apt-get update && apt-get install -y --no-install-recommends curl ca-certificates && rm -rf /var/lib/apt/lists/*
RUN curl -fsSL https://get.example.com/install.sh | sh
ENV API_TOKEN=tok_live_8f2b1c9d7e
COPY app /app
USER root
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
      hostPID: true
      terminationGracePeriodSeconds: 1
      containers:
        - name: api
          image: busybox:latest
          command: [sleep, "3600"]
          securityContext:
            privileged: true
            runAsUser: 0
YAML
