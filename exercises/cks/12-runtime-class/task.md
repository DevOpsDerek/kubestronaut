title: Sandbox untrusted workloads with a RuntimeClass
domain: System Hardening
minutes: 10
targets: local aks
namespace: cks-12
---
# Sandbox untrusted workloads with a RuntimeClass

Deployment `untrusted` in namespace `cks-12` runs code from customers. It must run in a sandboxed runtime,
only on nodes prepared for it.

1. Label exactly one worker node with `sandbox=true`.
2. Create a RuntimeClass named `sandboxed` with handler `runc`. Configure it so that Pods using it are only
   scheduled on nodes labelled `sandbox=true`.
3. Make Deployment `untrusted` use the RuntimeClass. All its Pods must be running.

This cluster has no gVisor, so the handler is `runc`. In the exam the handler is usually `runsc`, and the
node already has it installed; the steps are the same.
