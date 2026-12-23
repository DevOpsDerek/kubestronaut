title: Add control plane nodes to a cluster
domain: Cluster Architecture, Installation and Configuration
minutes: 10
targets: local
namespace: cka-22
disruptive: yes
---
# Add control plane nodes to a cluster

This exercise uses the kubeadm practice nodes (`./lab kubeadm`), and replaces any you already have. `kubeadm-cp` runs
the control plane of a cluster built with kubeadm and the control plane endpoint `kubeadm-lb:6443`: a load balancer
in front of the API servers on `kubeadm-cp`, `kubeadm-cp2` and `kubeadm-cp3`. `kubeadm-cp2` and `kubeadm-cp3` have
containerd, kubeadm and the kubelet installed, but are not part of any cluster yet.

Make the control plane highly available:

1. Join `kubeadm-cp2` and `kubeadm-cp3` to the cluster as control plane nodes, so that etcd has three members. The
   bootstrap token that `kubeadm init` printed has been deleted, and `kubeadm init` ran without `--upload-certs`.
2. When you finish, the load balancer must send connections to all three API servers. `./lab kubeadm status` shows
   which ones it uses.

Open a root shell on a node with `./lab node kubeadm-cp`, `./lab node kubeadm-cp2` or `./lab node kubeadm-cp3`, the
lab's version of `ssh`. On `kubeadm-cp`, `kubectl` works as the cluster admin.
