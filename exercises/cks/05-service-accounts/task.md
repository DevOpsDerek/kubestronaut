title: Lock down a ServiceAccount
domain: Cluster Hardening
minutes: 10
targets: local aks
namespace: cks-05
---
# Lock down a ServiceAccount

Deployment `worker` in namespace `cks-05` runs as the `default` ServiceAccount, which someone bound to
`cluster-admin` through the ClusterRoleBinding `cks-05-oops`. The app only needs to read ConfigMaps
in its own namespace, and it never calls the API with a mounted token.

1. Remove the excessive access.
2. Create a ServiceAccount `worker` that can only get and list ConfigMaps in `cks-05`, and use it.
3. Make sure no API token is mounted in the Pods.
