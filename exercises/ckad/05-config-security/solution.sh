# shellcheck shell=bash
kubectl -n ckad-05 create configmap app --from-literal=LOG_LEVEL=debug
kubectl -n ckad-05 create secret generic app --from-literal=token=s3cret
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: app, namespace: ckad-05 }
spec:
  terminationGracePeriodSeconds: 1
  volumes: [{ name: secret, secret: { secretName: app } }]
  containers:
    - name: app
      image: busybox:1.37
      command: [sleep, infinity]
      envFrom: [{ configMapRef: { name: app } }]
      volumeMounts: [{ name: secret, mountPath: /etc/app, readOnly: true }]
      securityContext:
        runAsUser: 1000
        runAsNonRoot: true
        readOnlyRootFilesystem: true
        allowPrivilegeEscalation: false
        capabilities: { drop: [ALL] }
YAML
kubectl -n ckad-05 wait --for=condition=Ready pod/app --timeout=120s
