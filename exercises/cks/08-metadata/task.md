title: Block the cloud metadata endpoint
domain: Cluster Setup
minutes: 7
targets: local aks
namespace: cks-08
---
# Block the cloud metadata endpoint

Cloud instance metadata at `169.254.169.254` can expose node credentials. In namespace `cks-08`, write a NetworkPolicy
`no-metadata` that stops every Pod from reaching that one address, while all other outgoing traffic (DNS and other
Pods included) keeps working.
