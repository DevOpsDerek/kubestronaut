title: Dynamic volume provisioning
domain: Storage
minutes: 8
targets: local aks
namespace: cka-02
---
# Dynamic volume provisioning

In namespace `cka-02`:

1. Create a PersistentVolumeClaim `data` for 1Gi, ReadWriteOnce, using the cluster's default StorageClass.
2. Create a Pod `writer` that mounts it at `/data` and writes the text `kubestronaut` to `/data/hello`.
   Keep the Pod running.

Question to answer for yourself: why does the claim stay `Pending` until the Pod exists?
