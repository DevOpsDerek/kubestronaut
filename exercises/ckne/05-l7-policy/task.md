title: Identity-aware HTTP policy
domain: Network Security and Policy
minutes: 12
targets: local aks
namespace: ckne-05
needs: cilium
---
# Identity-aware HTTP policy

In namespace `ckne-05`, write a CiliumNetworkPolicy named `api` for the Pods labelled `app: api`:

- Pods labelled `app: client` may send `GET /hostname` to port 8080
- every other path, method and client is refused

Compare the two failures: a refused path gets an HTTP 403, a refused client gets a timeout. Why?
