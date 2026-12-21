title: Allow only a trusted registry
domain: Supply Chain Security
minutes: 12
targets: local aks
namespace: cks-07
---
# Allow only a trusted registry

Use a built-in ValidatingAdmissionPolicy (no extra software) named `cks-07-registry`:

- in namespace `cks-07`, reject Pods if any container or init container image does not come from
  `registry.k8s.io/`
- other namespaces must not be affected
