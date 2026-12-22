title: Find why Pods will not start
domain: Troubleshooting
minutes: 8
targets: local aks
namespace: cka-18
---
# Find why Pods will not start

Deployment `worker` in namespace `cka-18` never becomes ready. **Do not change the Deployment**: it is correct.
Fix what it depends on so that both its Pods are Running and Ready.

Useful: `kubectl describe pod`, `kubectl logs POD -c CONTAINER`, `kubectl get events --sort-by=.lastTimestamp`.
