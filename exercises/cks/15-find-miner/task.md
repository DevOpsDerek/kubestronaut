title: Find a cryptominer process
domain: Monitoring, Logging and Runtime Security
minutes: 8
targets: local aks
namespace: cks-15
---
# Find a cryptominer process

A process called `xmrig` is running in a container somewhere in namespace `cks-15`. The manifests will not tell
you which: find it from the running processes.

1. Save the name of the Deployment it belongs to:
   `kubectl -n cks-15 create configmap answer --from-literal=deployment=<name>`
2. Scale only that Deployment to 0. Leave the others running.

Ways in: `ps` on the nodes (`docker exec -it kubestronaut-worker bash`, then `ps -eo pid,comm | grep xmrig`
and `crictl ps` / `crictl inspect`), or `kubectl exec` into each Pod and run `ps`.
