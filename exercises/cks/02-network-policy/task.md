title: Default-deny networking
domain: Cluster Setup
minutes: 12
targets: local aks
namespace: cks-02
---
# Default-deny networking

Pods `client` and `intruder` can both reach Service `api` in namespace `cks-02`. Using NetworkPolicies:

1. Deny all ingress and egress in the namespace by default.
2. Allow Pods labelled `app: client` to reach Pods labelled `app: api` on TCP 8080, and nothing else.
3. Let the client resolve DNS names.

Remember that traffic needs to be allowed on both the sending and the receiving side.
