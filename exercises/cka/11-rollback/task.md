title: Roll back a failed release
domain: Workloads & Scheduling
minutes: 5
targets: local aks
namespace: cka-11
---
# Roll back a failed release

The latest release of Deployment `shop` in namespace `cka-11` does not start.

1. Return it to the previous working revision using the rollout history.
2. Then change its strategy so that a future release never drops below the full number of replicas and adds at most
   1 extra Pod at a time.
