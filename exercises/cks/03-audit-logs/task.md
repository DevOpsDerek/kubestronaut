title: Kubernetes audit logging
domain: Monitoring, Logging and Runtime Security
minutes: 18
targets: local
namespace: cks-03
disruptive: yes
---
# Kubernetes audit logging

Turn on audit logging in the API server (`./lab node` opens a shell on the control plane):

1. Write a policy at `/etc/kubernetes/audit/policy.yaml` that records requests for Secrets at `Metadata`
   level and nothing else.
2. Send the log to `/var/log/kubernetes/audit/audit.log`, keeping 7 days and at most 2 backups.
3. The API server must come back healthy.

If it does not come back, look at `crictl ps -a` and `/var/log/pods` on the node. A backup of the original
manifest is at `/etc/kubernetes/kube-apiserver.yaml.cks03`.
