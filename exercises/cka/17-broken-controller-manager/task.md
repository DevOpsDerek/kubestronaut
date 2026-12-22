title: Fix a broken controller manager
domain: Troubleshooting
minutes: 8
targets: local
namespace: cka-17
disruptive: yes
---
# Fix a broken controller manager

Deployment `web` in namespace `cka-17` was created a while ago but has no Pods at all, and scaling it does nothing.

Find out why and fix the cluster so `web` gets its 2 Pods. The control plane node is `kubestronaut-control-plane`:
reach it with `docker exec -it kubestronaut-control-plane bash` (the exam equivalent of `ssh`).
