title: Least-privilege RBAC
domain: Cluster Architecture, Installation & Configuration
minutes: 8
targets: local aks
namespace: cka-01
---
# Least-privilege RBAC

In namespace `cka-01`:

1. Create a ServiceAccount named `deployer`.
2. Allow it to get, list, create and update Deployments in this namespace only.
3. It must not be able to delete Deployments or read Secrets.
