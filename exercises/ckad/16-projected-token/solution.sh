# shellcheck shell=bash
kubectl -n ckad-16 create serviceaccount reporter
kubectl -n ckad-16 create role configmap-reader --verb=get,list --resource=configmaps
kubectl -n ckad-16 create rolebinding reporter --role=configmap-reader --serviceaccount=ckad-16:reporter
kubectl -n ckad-16 patch serviceaccount default -p '{"automountServiceAccountToken":false}'
kubectl -n ckad-16 patch deploy reporter --type=strategic -p '
spec:
  template:
    spec:
      serviceAccountName: reporter
      containers:
        - name: busybox
          volumeMounts: [{ name: vault-token, mountPath: /var/run/secrets/vault, readOnly: true }]
      volumes:
        - name: vault-token
          projected:
            sources:
              - serviceAccountToken: { audience: vault, expirationSeconds: 3600, path: token }
'
kubectl -n ckad-16 rollout status deploy/reporter --timeout=120s
