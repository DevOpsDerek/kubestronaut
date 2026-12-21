# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: app, namespace: ckad-01 }
spec:
  terminationGracePeriodSeconds: 1
  volumes: [{ name: logs, emptyDir: {} }]
  initContainers:
    - name: logger
      image: busybox:1.37
      restartPolicy: Always # this is what makes it a sidecar
      command: [sh, -c, "tail -n +1 -F /var/log/app/out.log"]
      volumeMounts: [{ name: logs, mountPath: /var/log/app }]
  containers:
    - name: app
      image: busybox:1.37
      command: [sh, -c, "while true; do date >> /var/log/app/out.log; sleep 2; done"]
      volumeMounts: [{ name: logs, mountPath: /var/log/app }]
YAML
kubectl -n ckad-01 wait --for=condition=Ready pod/app --timeout=120s
sleep 4
