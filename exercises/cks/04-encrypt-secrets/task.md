title: Encrypt Secrets at rest
domain: Minimize Microservice Vulnerabilities
minutes: 18
targets: local
namespace: cks-04
disruptive: yes
---
# Encrypt Secrets at rest

Secrets are stored in etcd unencrypted. On the control plane node:

1. Create `/etc/kubernetes/enc/enc.yaml`, an EncryptionConfiguration that encrypts Secrets with
   `secretbox` (or `aescbc`) and can still read existing unencrypted ones.
2. Make the API server use it.
3. Secret `old` in namespace `cks-04` already exists. Make sure it ends up encrypted too.

A backup of the original manifest is at `/etc/kubernetes/kube-apiserver.yaml.cks04`.
