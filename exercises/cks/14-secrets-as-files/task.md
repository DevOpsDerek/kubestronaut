title: Move a Secret out of environment variables
domain: Minimize Microservice Vulnerabilities
minutes: 7
targets: local aks
namespace: cks-14
---
# Move a Secret out of environment variables

Deployment `billing` in namespace `cks-14` reads its database password from Secret `db` through an environment
variable, which leaks into crash dumps and child processes. Change it so that:

- no container gets any value from a Secret through environment variables
- Secret `db` is mounted read-only at `/etc/db`, with file permissions `0400`, so the password is in
  `/etc/db/password`
- Pods do not get a ServiceAccount token mounted

All replicas must be running afterwards.
