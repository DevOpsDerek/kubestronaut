# 7. StorageClasses, volumes and claims

Exam domain: Storage.

A PersistentVolumeClaim asks for storage; a PersistentVolume is the storage; a StorageClass says how to make
volumes on demand. Start with the class a claim gets when it names none:

```bash
kubectl create namespace walk
kubectl get storageclass
kubectl get storageclass standard -o yaml | grep -E '^(provisioner|reclaimPolicy|volumeBindingMode|allowVolumeExpansion)'
```

`volumeBindingMode: WaitForFirstConsumer` means nothing is created until a Pod uses the claim, so that the volume
can be made on the node where the Pod is scheduled. Watch that happen:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: data }
spec:
  accessModes: [ReadWriteOnce]
  resources: { requests: { storage: 1Gi } }
YAML
kubectl -n walk get pvc data                        # Pending
kubectl -n walk describe pvc data | tail -n 2       # waiting for first consumer to be created before binding
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: writer }
spec:
  containers:
  - name: c
    image: busybox:1.37
    command: [sh, -c, 'date > /data/written-at; sleep 3600']
    volumeMounts: [{ name: d, mountPath: /data }]
  volumes: [{ name: d, persistentVolumeClaim: { claimName: data } }]
YAML
kubectl -n walk wait --for=condition=Ready pod/writer --timeout=2m
kubectl -n walk get pvc data                        # Bound
kubectl get pv | grep walk/data                     # made by the provisioner, with the class's reclaim policy
```

The data outlives the Pod. This provisioner makes volumes in a directory on one node, so the volume carries node
affinity and any later Pod that uses it is scheduled on that node:

```bash
kubectl -n walk delete pod writer --now
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: reader }
spec:
  restartPolicy: Never
  containers:
  - name: c
    image: busybox:1.37
    command: [cat, /data/written-at]
    volumeMounts: [{ name: d, mountPath: /data }]
  volumes: [{ name: d, persistentVolumeClaim: { claimName: data } }]
YAML
sleep 10
kubectl -n walk logs reader                         # the date the writer wrote
kubectl get pv "$(kubectl -n walk get pvc data -o jsonpath='{.spec.volumeName}')" \
  -o jsonpath='{.spec.nodeAffinity.required.nodeSelectorTerms[0].matchExpressions[0].values[0]}{"\n"}'
```

**Volumes made by hand.** An administrator can create a PersistentVolume directly, and a claim binds to it when the
class, the access mode and the size all fit:

```bash
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: PersistentVolume
metadata: { name: walk-manual }
spec:
  capacity: { storage: 500Mi }
  accessModes: [ReadWriteOnce]
  persistentVolumeReclaimPolicy: Retain
  storageClassName: manual
  hostPath: { path: /tmp/walk-manual, type: DirectoryOrCreate }
YAML
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: too-big }
spec:
  storageClassName: manual
  accessModes: [ReadWriteOnce]
  resources: { requests: { storage: 1Gi } }
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: small }
spec:
  storageClassName: manual
  accessModes: [ReadWriteOnce]
  resources: { requests: { storage: 200Mi } }
YAML
sleep 5
kubectl -n walk get pvc too-big small               # too-big Pending; small Bound, with all 500Mi
kubectl get pv walk-manual
```

There is no StorageClass called `manual`. The name only has to match between the volume and the claim. A claim that
sets `storageClassName: ""` binds only to volumes with no class, while a claim with no `storageClassName` line at all
gets the default class.

With `Retain`, deleting the claim keeps the volume and its data, and the volume is not offered to anyone else until
an administrator clears the old claim reference:

```bash
kubectl -n walk delete pvc small
kubectl get pv walk-manual                          # Released, not Available
kubectl patch pv walk-manual --type=json -p '[{"op":"remove","path":"/spec/claimRef"}]'
kubectl get pv walk-manual                          # Available again
```

Last, try to grow the first claim:

```bash
kubectl -n walk patch pvc data -p '{"spec":{"resources":{"requests":{"storage":"2Gi"}}}}'
```

It is refused, because the class does not set `allowVolumeExpansion: true` (the `grep` at the start found no such
line). With a class that allows it, you edit the claim's request, never the volume, and a claim can only grow.

Check yourself:

1. A claim stays `Pending` with "waiting for first consumer". Is anything wrong?
2. A claim asks for 1Gi of class `manual`, and the only `manual` volume has 500Mi. What happens?
3. What is the difference between `storageClassName: ""` and leaving the field out?
4. A `Retain` volume shows `Released`. How do you make it usable again, and what happens to its data?

Then practise: `./lab begin cka-02` (dynamic provisioning), `cka-10` (bind a claim to a specific volume) and
`cka-19` (change the default StorageClass).

Clean up:

```bash
kubectl delete namespace walk
kubectl delete pv walk-manual
```
