title: Separate environments with a cluster-wide policy
domain: Network Security and Policy
minutes: 10
targets: local aks
namespace: ckne-18
needs: cilium
---
# Separate environments with a cluster-wide policy

Three namespaces are labelled by environment: `ckne-18` (`env=dev`), `ckne-18-stage` (`env=stage`) and
`ckne-18-prod` (`env=prod`). Each runs a Pod `client` and a Pod `api` with a Service `api`.

Create **one** `CiliumClusterwideNetworkPolicy` called `no-dev-to-prod` so that:

- Pods in any namespace labelled `env=dev` cannot connect to Pods in namespaces labelled `env=prod`
- all other traffic keeps working as before: stage to prod, dev to stage, prod to itself, and so on

The rule must follow the namespace **labels**, so that a new `env=dev` namespace is blocked too.

Hint: Cilium exposes namespace labels to selectors as `io.cilium.k8s.namespace.labels.<label>`. Look at
`enableDefaultDeny` and the `ingressDeny` (or `egressDeny`) rules.
