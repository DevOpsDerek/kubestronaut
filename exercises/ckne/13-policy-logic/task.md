title: Fix a policy that allows too much
domain: Network Security and Policy
minutes: 8
targets: local aks
namespace: ckne-13
---
# Fix a policy that allows too much

NetworkPolicy `api` in namespace `ckne-13` should let in only Pods labelled `app: client` **from this namespace**. It also
lets in every other Pod here, such as `intruder`.

Correct the policy without renaming it or adding another.
