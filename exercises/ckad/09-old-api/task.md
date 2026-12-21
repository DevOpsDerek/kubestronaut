title: Repair an outdated manifest
domain: Application Observability and Maintenance
minutes: 6
targets: local aks
namespace: ckad-09
---
# Repair an outdated manifest

`work/ckad-09/app.yaml` was written for a very old cluster and cannot be applied. Correct the file and apply it.
The names, schedule, host and Service port must stay as they are.

Useful: `kubectl explain`, `kubectl api-resources`.
