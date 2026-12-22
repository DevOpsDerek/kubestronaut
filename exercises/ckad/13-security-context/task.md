title: Lock down a container with a security context
domain: Application Environment, Configuration and Security
minutes: 8
targets: local aks
namespace: ckad-13
---
# Lock down a container with a security context

Update Deployment `app` in namespace `ckad-13` so that:

- every container runs as user **1000** and group **3000**, and volumes are owned by group **2000**
- container `app` cannot gain more privileges than its parent process
- it drops **all** Linux capabilities, then adds back only `NET_BIND_SERVICE`
- its root file system is read-only; it still needs to write to `/tmp`, so mount an `emptyDir` there

All replicas must be running afterwards.
