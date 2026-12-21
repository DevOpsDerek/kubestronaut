# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: PersistentVolume
metadata: { name: cka-10-pv }
spec:
  capacity: { storage: 1Gi }
  accessModes: [ReadWriteOnce]
  storageClassName: manual # no such StorageClass is needed; the two names just have to match
  persistentVolumeReclaimPolicy: Retain
  hostPath: { path: /tmp/cka-10 }
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: static, namespace: cka-10 }
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: manual
  resources: { requests: { storage: 500Mi } }
YAML
kubectl -n cka-10 wait --for=jsonpath='{.status.phase}'=Bound pvc/static --timeout=60s
