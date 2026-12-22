title: Lock down a namespace, egress included
domain: Network Security and Policy
minutes: 10
targets: local aks
namespace: ckne-17
---
# Lock down a namespace, egress included

Namespace `ckne-17` runs Pods `app`, `db` and `cache`. Using standard NetworkPolicies:

1. Create `default-deny`: no Pod in the namespace may send or receive anything unless another policy allows it.
2. Create `allow-dns`: every Pod in the namespace may query the cluster DNS, and **only** the CoreDNS Pods
   (label `k8s-app=kube-dns` in `kube-system`), on UDP and TCP 53.
3. Add what is needed (name the policies as you like) so that `app` may connect to `db` on TCP 5432.
   Nothing else is allowed.

Test with `kubectl -n ckne-17 exec app -- /agnhost connect db:5432 --timeout=2s` (prints nothing on success).
