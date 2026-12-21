title: A Service without a selector
domain: Service Networking and DNS
minutes: 8
targets: local aks
namespace: ckne-11
---
# A Service without a selector

A database that Kubernetes does not manage listens on port 8080. Its address is in the ConfigMap `external` in
namespace `ckne-11`.

Make it reachable inside the cluster as `external-db`, port 80, using a Service **without** a selector and an
EndpointSlice that you write yourself. Do not use an ExternalName Service.
