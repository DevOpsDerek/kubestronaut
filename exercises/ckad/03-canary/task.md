title: Canary with plain Deployments
domain: Application Deployment
minutes: 10
targets: local aks
namespace: ckad-03
---
# Canary with plain Deployments

Deployment `web` (4 replicas) serves Service `web` in namespace `ckad-03`.

Release a canary beside it, using only Deployments and the existing Service:

- a Deployment `web-canary` with 1 replica, whose Pods carry the label `track: canary`
- the Service must send it about 20% of requests
- the two Deployments must not fight over each other's Pods
