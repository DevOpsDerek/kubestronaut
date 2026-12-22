# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: web, namespace: ckad-11 }
spec:
  terminationGracePeriodSeconds: 1
  initContainers:
    - name: fetch
      image: busybox:1.37
      command: [sh, -c, 'echo "hello from init" > /work/index.html']
      volumeMounts: [{ name: content, mountPath: /work }]
  containers:
    - name: server
      image: busybox:1.37
      command: [httpd, -f, -p, "8080", -h, /www]
      volumeMounts: [{ name: content, mountPath: /www }]
  volumes: [{ name: content, emptyDir: {} }]
YAML
kubectl -n ckad-11 wait --for=condition=Ready pod/web --timeout=120s
