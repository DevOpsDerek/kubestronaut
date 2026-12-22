title: Change the default StorageClass
domain: Storage
minutes: 8
targets: local
namespace: cka-19
disruptive: yes
---
# Change the default StorageClass

1. Create a StorageClass `keep` that uses the same provisioner as the current default class, binds volumes only
   when a Pod uses them, and **keeps** the volume when its claim is deleted.
2. Make `keep` the cluster's default StorageClass. There must be only one default.
3. In namespace `cka-19`, create a PersistentVolumeClaim `data` of 1Gi (ReadWriteOnce) **without** naming a
   StorageClass, and a Pod `app` (image `busybox:1.37`, command `sleep 3600`) that mounts it at `/data`.

`./lab reset cka-19` puts the original default back.
