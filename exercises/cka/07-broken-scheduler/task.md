title: Repair the control plane
domain: Troubleshooting
minutes: 10
targets: local
namespace: cka-07
disruptive: yes
---
# Repair the control plane

New Pods stay `Pending` everywhere in the cluster, including the Pod `stuck` in namespace `cka-07`.

Find the faulty control plane component and fix it. Do not bypass it by setting `nodeName`.
Static Pod manifests are in `/etc/kubernetes/manifests` on the control plane node (`./lab node`).
