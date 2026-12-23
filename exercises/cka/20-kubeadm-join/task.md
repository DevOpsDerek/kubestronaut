title: Join a worker node with kubeadm
domain: Cluster Architecture, Installation and Configuration
minutes: 8
targets: local
namespace: cka-20
disruptive: yes
---
# Join a worker node with kubeadm

This exercise uses the kubeadm practice nodes (`./lab kubeadm`), and replaces any you already have. `kubeadm-cp` runs
the control plane of a cluster built with kubeadm. `kubeadm-worker` has containerd, kubeadm and the kubelet
installed, but is not part of any cluster yet.

1. Join `kubeadm-worker` to the cluster as a worker node. The bootstrap token that `kubeadm init` printed has since
   been deleted.
2. Label the node `kubeadm-worker` with `node-role.kubernetes.io/worker=`, so that `kubectl get nodes` shows its role.

Open a root shell on a node with `./lab node kubeadm-cp` or `./lab node kubeadm-worker`, the lab's version of `ssh`.
On `kubeadm-cp`, `kubectl` works as the cluster admin.
