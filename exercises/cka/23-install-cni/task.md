title: Install a Pod network on a new cluster
domain: Cluster Architecture, Installation and Configuration
minutes: 10
targets: local
namespace: cka-23
disruptive: yes
docs: https://kubernetes.io/docs/setup/production-environment/tools/kubeadm/create-cluster-kubeadm/#pod-network https://github.com/flannel-io/flannel/blob/master/README.md
---
# Install a Pod network on a new cluster

This exercise uses the kubeadm practice nodes (`./lab kubeadm`), and replaces any you already have.

Someone built a two-node cluster with kubeadm on `kubeadm-cp` and `kubeadm-worker`, but never installed a network
plugin: CoreDNS is `Pending`, and new Pods cannot get an address. Open a shell on the control plane node with
`./lab node kubeadm-cp`, where `kubectl` acts as the cluster's administrator.

Install Flannel from the manifest of its v0.29.0 release:

    https://github.com/flannel-io/flannel/releases/download/v0.29.0/kube-flannel.yml

When you finish:

- Flannel runs on both nodes, and both nodes are `Ready`.
- Pods get addresses from the Pod CIDR that the cluster was built with. Find it; do not rebuild the cluster.
- CoreDNS runs, and each node can reach Pods on the other.
