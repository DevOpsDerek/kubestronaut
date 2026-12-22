title: Roll back a Helm release
domain: Application Deployment
minutes: 6
targets: local aks
namespace: ckad-15
---
# Roll back a Helm release

Release `shop` in namespace `ckad-15` was upgraded and the new revision does not work.

1. Find out which image tag the **broken** revision used, and save it:
   `kubectl -n ckad-15 create configmap answer --from-literal=tag=<tag>`
2. Roll the release back to the last revision that worked.

Hints: `helm history`, `helm get values --revision N`, `helm rollback`.
