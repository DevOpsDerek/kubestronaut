title: Fix findings from a static analysis scan
domain: Supply Chain Security
minutes: 10
targets: local aks
namespace: cks-17
---
# Fix findings from a static analysis scan

A scanner flagged `work/cks-17/Dockerfile` and `work/cks-17/deploy.yaml`. Fix every finding in the files, then
apply `deploy.yaml` (the Pod must become Ready). You do not need to build the image.

Dockerfile:
1. The base image is not pinned to a version.
2. A script from the internet is piped straight into a shell.
3. A credential is baked into the image.
4. The container runs as root. Make it run as user ID `10001`.

deploy.yaml:
5. The image uses a moving tag. Use `busybox:1.37`.
6. The container is privileged.
7. The Pod shares the node's process namespace.
8. It does not refuse to run as root. Require non-root, as user `10001`.
