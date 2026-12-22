title: Run a log agent on every node with a DaemonSet
domain: Application Design and Build
minutes: 7
targets: local aks
namespace: ckad-19
---
# Run a log agent on every node with a DaemonSet

In namespace `ckad-19`, create a DaemonSet `log-agent` that:

- runs one Pod on **every** node of the cluster, control plane nodes included
- uses image `busybox:1.37` with the command `sh -c 'while true; do ls /host/var/log/containers | wc -l; sleep 30; done'`
- mounts the node's `/var/log` at `/host/var/log`, **read-only**
- requests `10m` CPU and `16Mi` memory
- labels its Pods `app: log-agent`

There is no `kubectl create daemonset`: start from another generator's YAML and change it.
