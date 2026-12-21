title: Quotas and default limits
domain: Application Environment, Configuration and Security
minutes: 7
targets: local aks
namespace: ckad-07
---
# Quotas and default limits

In namespace `ckad-07`:

1. Create a ResourceQuota `team` that allows at most 5 Pods, and 1 CPU and 1Gi of memory in total requests.
2. Create a LimitRange `defaults` so that a container that sets nothing gets requests of `100m` CPU and `64Mi` memory,
   and a memory limit of `128Mi`.
3. Create a Pod `plain` (image `registry.k8s.io/pause:3.10`) without any resources in its manifest, to prove it.
