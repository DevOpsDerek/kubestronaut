title: Kustomize overlay
domain: Application Deployment
minutes: 10
targets: local aks
namespace: ckad-06
---
# Kustomize overlay

A Kustomize base is in `work/ckad-06/base`. Without editing it, write an overlay in
`work/ckad-06/overlays/prod` that:

- deploys into namespace `ckad-06`
- prefixes every name with `prod-`
- sets 3 replicas
- adds the label `env: prod` to every resource

Apply it with `kubectl apply -k`.
