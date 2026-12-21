title: Configuration and SecurityContext
domain: Application Environment, Configuration and Security
minutes: 12
targets: local aks
namespace: ckad-05
---
# Configuration and SecurityContext

In namespace `ckad-05`:

1. Create a ConfigMap `app` with `LOG_LEVEL=debug`, and a Secret `app` with `token=s3cret`.
2. Create a Pod `app` (busybox, `sleep infinity`) that has `LOG_LEVEL` as an environment variable and the
   Secret mounted as files in `/etc/app`.
3. The container must run as user 1000, refuse to run as root, have a read-only root filesystem, allow
   no privilege escalation, and drop all capabilities.
