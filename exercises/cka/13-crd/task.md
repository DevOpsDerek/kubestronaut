title: Work with custom resources
domain: Cluster Architecture, Installation & Configuration
minutes: 7
targets: local aks
namespace: cka-13
---
# Work with custom resources

An operator team left a CustomResourceDefinition in `work/cka-13/widgets.yaml`. It has not been applied yet.

1. Apply it. The API server rejects it as it stands: read the error and fix the file.
2. Create a `Widget` called `blue` in namespace `cka-13` with `spec.size: 3` and `spec.colour: blue`.
3. Another CRD in group `lab.example.com` is already installed. Find its **short name** and save it:
   `kubectl -n cka-13 create configmap answer --from-literal=short=<short name>`

Hints: `kubectl api-resources --api-group=lab.example.com`, and `kubectl explain widget.spec` once it is applied.
