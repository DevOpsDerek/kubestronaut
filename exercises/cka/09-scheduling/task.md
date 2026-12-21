title: Control where Pods run
domain: Workloads & Scheduling
minutes: 7
targets: local aks
namespace: cka-09
---
# Control where Pods run

In namespace `cka-09`, create a Deployment `spread` (image `registry.k8s.io/pause:3.10`, 2 replicas) that:

- never puts two of its Pods on the same node (a hard rule)
- may also run on nodes with the taint `dedicated=infra:NoSchedule`
- only runs on nodes whose label `kubernetes.io/os` is `linux`
