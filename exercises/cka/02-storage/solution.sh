# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: data, namespace: cka-02 }
spec:
  accessModes: [ReadWriteOnce]
  resources: { requests: { storage: 1Gi } }
---
apiVersion: v1
kind: Pod
metadata: { name: writer, namespace: cka-02 }
spec:
  terminationGracePeriodSeconds: 1
  volumes: [{ name: data, persistentVolumeClaim: { claimName: data } }]
  containers:
    - name: c
      image: busybox:1.37
      command: [sh, -c, "echo kubestronaut > /data/hello && sleep infinity"]
      volumeMounts: [{ name: data, mountPath: /data }]
YAML
kubectl -n cka-02 wait --for=condition=Ready pod/writer --timeout=180s
# The default class uses volumeBindingMode WaitForFirstConsumer: the volume is
# created on (or in the zone of) whichever node the Pod is scheduled to.
