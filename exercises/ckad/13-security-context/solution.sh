# shellcheck shell=bash
kubectl -n ckad-13 patch deploy app --type=strategic -p '
spec:
  template:
    spec:
      securityContext: { runAsUser: 1000, runAsGroup: 3000, fsGroup: 2000 }
      containers:
        - name: app
          securityContext:
            allowPrivilegeEscalation: false
            readOnlyRootFilesystem: true
            capabilities: { drop: [ALL], add: [NET_BIND_SERVICE] }
          volumeMounts: [{ name: tmp, mountPath: /tmp }]
      volumes: [{ name: tmp, emptyDir: {} }]
'
kubectl -n ckad-13 rollout status deploy/app --timeout=120s
