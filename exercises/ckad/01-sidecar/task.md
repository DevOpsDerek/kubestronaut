title: Native sidecar container
domain: Application Design and Build
minutes: 10
targets: local aks
namespace: ckad-01
---
# Native sidecar container

In namespace `ckad-01`, create a Pod `app` with:

- a main container `app` (busybox) that appends the date to `/var/log/app/out.log` every 2 seconds
- a *native* sidecar `logger` (busybox) that streams that file to its own stdout. It must start before
  the main container and keep running beside it
- a shared volume that lasts only as long as the Pod
