title: Restrict an app's traffic with network policies
domain: Services and Networking
minutes: 8
targets: local aks
namespace: ckad-14
---
# Restrict an app's traffic with network policies

Namespace `ckad-14` runs Pods `frontend`, `api`, `db` and `other`. Write NetworkPolicies so that:

- `api` accepts traffic **only from `frontend`**, on TCP 8080
- `api` may send traffic **only to `db`** on TCP 5432, plus DNS (UDP and TCP 53) to any namespace
- everything else about the other Pods stays as it is

Use the Pods' existing labels; do not change the Pods. Test with
`kubectl -n ckad-14 exec frontend -- /agnhost connect api:8080 --timeout=2s` (it prints nothing when it works).
