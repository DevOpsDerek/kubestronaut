title: mTLS and workload authorization with Istio
domain: Network Security and Policy
minutes: 15
targets: local aks
namespace: ckne-10
---
> **Known issue:** the check sometimes still sees `intruder` getting through after a correct solution. If `./lab check`
> fails only on that line, wait a minute and check again. This exercise is left out of the mock exams until that is fixed.

# mTLS and workload authorization with Istio

Istio is installed (the setup did that) and injects a sidecar into Pods in namespace `ckne-10`. Pods `client` and
`intruder` run with ServiceAccounts of the same names. Pod `legacy` has no sidecar. All three can reach
Service `api`.

1. Create a PeerAuthentication `default` so that every workload in the namespace accepts only mutual TLS.
2. Create an AuthorizationPolicy `api` for the Pods labelled `app: api` that allows only the ServiceAccount
   `client`, and only `GET /hostname`.

Before you check: which of the three Pods gets a 403, which gets a broken connection, and why?
