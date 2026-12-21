title: Bind a claim to a specific volume
domain: Storage
minutes: 8
targets: local aks
namespace: cka-10
---
# Bind a claim to a specific volume

1. Create a PersistentVolume `cka-10-pv`: 1Gi, ReadWriteOnce, class `manual`, hostPath `/tmp/cka-10`, and it must
   survive the deletion of its claim.
2. In namespace `cka-10`, create a claim `static` for 500Mi that binds to it.
