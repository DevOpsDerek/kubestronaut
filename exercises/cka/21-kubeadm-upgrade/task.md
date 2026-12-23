title: Upgrade the control plane node with kubeadm
domain: Cluster Architecture, Installation and Configuration
minutes: 12
targets: local
namespace: cka-21
disruptive: yes
---
# Upgrade the control plane node with kubeadm

This exercise uses the kubeadm practice nodes (`./lab kubeadm`), and replaces any you already have. It builds a
two-node Kubernetes 1.36 cluster with kubeadm, which takes about two minutes. Both nodes were installed from the
official package repository, pkgs.k8s.io, and need internet access to reach it.

Upgrade the control plane node, `kubeadm-cp`, to the newest 1.37 patch release: the control plane components, and
kubeadm, the kubelet and kubectl on that node. Leave `kubeadm-worker` on 1.36.

When you finish, `kubeadm-cp` must accept Pods again, and the three packages must still be held.

Open a root shell on the node with `./lab node kubeadm-cp`, the lab's version of `ssh`. `kubectl` works there as the
cluster admin.
