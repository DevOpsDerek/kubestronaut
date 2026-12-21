title: Fix a broken application
domain: Troubleshooting
minutes: 10
targets: local aks
namespace: cka-03
---
# Fix a broken application

The `web` application in namespace `cka-03` should answer on Service `web`, port 80. It does not.

There are three separate faults. Fix them all without deleting the namespace, and keep 2 replicas.
