# shellcheck shell=bash
kubectl label ns cks-01 pod-security.kubernetes.io/enforce=restricted
kubectl -n cks-01 patch deploy web --patch-file /dev/stdin <<'YAML'
spec:
  template:
    spec:
      securityContext:
        runAsNonRoot: true
        runAsUser: 1000
        seccompProfile: { type: RuntimeDefault }
      containers:
        - name: web
          securityContext:
            allowPrivilegeEscalation: false
            capabilities: { drop: [ALL] }
YAML
kubectl -n cks-01 rollout status deploy/web --timeout=120s
