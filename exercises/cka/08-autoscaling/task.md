title: Autoscale a Deployment
domain: Workloads & Scheduling
minutes: 7
targets: local aks
namespace: cka-08
---
# Autoscale a Deployment

Deployment `api` in namespace `cka-08` has no resource requests, so CPU autoscaling cannot work.

1. Give its container a CPU request of `100m`.
2. Create a HorizontalPodAutoscaler `api` with 2 to 5 replicas, targeting 50% average CPU utilization.
3. Confirm that `kubectl get hpa` shows a real percentage, not `<unknown>`.
