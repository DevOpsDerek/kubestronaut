# 6. ConfigMaps, Secrets and volumes

Exam domain: Kubernetes Fundamentals, Container Orchestration (storage).

```bash
kubectl create namespace walk
kubectl -n walk create configmap app --from-literal=GREETING=hello
kubectl -n walk create secret generic db --from-literal=password=not-really-secret
kubectl -n walk get secret db -o jsonpath='{.data.password}'; echo
kubectl -n walk get secret db -o jsonpath='{.data.password}' | base64 -d; echo
kubectl get storageclass
```

The second command shows that a Secret is only base64-encoded: anyone allowed to read it sees the value.

A Pod that uses both, plus a claim for storage:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: data }
spec:
  accessModes: [ReadWriteOnce]
  resources: { requests: { storage: 1Gi } }
---
apiVersion: v1
kind: Pod
metadata: { name: app }
spec:
  containers:
  - name: app
    image: busybox:1.37
    command: [sh, -c, 'echo $GREETING > /data/hello; ls /secret; sleep 3600']
    envFrom: [{ configMapRef: { name: app } }]
    volumeMounts:
    - { name: data, mountPath: /data }
    - { name: secret, mountPath: /secret, readOnly: true }
  volumes:
  - { name: data, persistentVolumeClaim: { claimName: data } }
  - { name: secret, secret: { secretName: db } }
YAML
kubectl -n walk wait --for=condition=Ready pod/app --timeout=2m
kubectl -n walk get pvc,pv
kubectl -n walk exec app -- cat /data/hello
```

Check yourself:

1. Which object created the PersistentVolume? (The default StorageClass, through its provisioner.)
2. What happens to the data in `/data` if the Pod is deleted? And if the claim is deleted?
3. Why is a mounted Secret file usually safer than an environment variable?

Clean up: `kubectl delete namespace walk`
