title: A Service with no endpoints
domain: Service Networking and DNS
minutes: 10
targets: local aks
namespace: ckne-01
---
# A Service with no endpoints

Service `api` in namespace `ckne-01` does not answer, although its Pods are `Running`.

1. Fix it. There are two faults, one in the Deployment and one in the Service.
2. Add a headless Service `api-peers` for the same Pods that also lists Pods which are not ready yet.
