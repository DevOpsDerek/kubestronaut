title: Pod Security Standards
domain: Minimize Microservice Vulnerabilities
minutes: 10
targets: local aks
namespace: cks-01
---
# Pod Security Standards

Enforce the `restricted` Pod Security Standard on namespace `cks-01`. Then fix Deployment `web` so that its
Pods are admitted and running. Do not weaken the policy.

Hint: `kubectl label --dry-run=server` shows what would be rejected.
