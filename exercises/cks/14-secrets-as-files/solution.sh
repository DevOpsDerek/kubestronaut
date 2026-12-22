# shellcheck shell=bash
kubectl -n cks-14 patch deploy billing --type=json -p '[{"op":"remove","path":"/spec/template/spec/containers/0/env"}]'
kubectl -n cks-14 patch deploy billing --type=strategic -p '
spec:
  template:
    spec:
      automountServiceAccountToken: false
      containers:
        - name: billing
          volumeMounts: [{ name: db, mountPath: /etc/db, readOnly: true }]
      volumes: [{ name: db, secret: { secretName: db, defaultMode: 0400 } }]
'
kubectl -n cks-14 rollout status deploy/billing --timeout=120s
