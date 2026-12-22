title: Find a failing DNS lookup with Hubble
domain: Observability
minutes: 8
targets: local aks
namespace: ckne-19
needs: cilium
---
# Find a failing DNS lookup with Hubble

Pod `app` in namespace `ckne-19` should call the `inventory` service, but every call fails. Its configuration
is encoded, so read the answer from the network rather than from the Pod spec.

1. Use Hubble to find the exact name `app` is trying to resolve. Save it:
   `kubectl -n ckne-19 create configmap answer --from-literal=name=<name>`
2. Without changing Pod `app`, make that name work: add a Service with that name in `ckne-19` that sends
   traffic to the `inventory` Pods. Then `kubectl -n ckne-19 logs app --tail=3` shows `OK`.

Hint: `hubble observe --namespace ckne-19 --protocol dns`. Each Cilium agent sees only its own node: run it in
the agent on `app`'s node, or port-forward Hubble Relay (see `docs/commands/cilium-hubble-istio.md`).
