title: Fix CIS benchmark failures on the control plane
domain: Cluster Setup
minutes: 12
targets: local
namespace: cks-20
disruptive: yes
---
# Fix CIS benchmark failures on the control plane

`kube-bench` is installed on the control plane node, `kubestronaut-control-plane`. It runs the CIS Kubernetes
Benchmark's checks against the processes and files on that node. Open a shell there with
`./lab node kubestronaut-control-plane`, the lab's version of `ssh`.

A scan found these failures. Fix all of them, so that kube-bench reports each one as `PASS`:

- `1.1.13`: the administrative kubeconfig files are readable by more than their owner.
- `1.2.6`, `1.2.7` and `1.2.8`: the API server authorises every request. It must use Node and RBAC authorisation.
- `1.2.15`, `1.3.2` and `1.4.1`: the API server, the controller manager and the scheduler serve profiling data.
- `2.2`: etcd accepts clients that present no certificate.

Change only what these checks need, and leave the other failures alone: some are expected on a cluster built with
kubeadm. When you finish, every control plane component must be running again.

Backups of the four manifests are in `/etc/kubernetes/*.yaml.cks20`. Do not copy them back: practise finding the
settings.
