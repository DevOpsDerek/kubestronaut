title: Find and remove risky workloads
domain: Monitoring, Logging and Runtime Security
minutes: 8
targets: local aks
namespace: cks-09
---
# Find and remove risky workloads

Several Deployments run in namespace `cks-09`. Find those that break either rule, and scale **only those** to 0:

- no container may be privileged
- no Pod may mount a directory from the host

Leave the others running.
