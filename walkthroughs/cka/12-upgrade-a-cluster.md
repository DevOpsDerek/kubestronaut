# 12. Upgrade a cluster with kubeadm

Exam domain: Cluster Architecture, Installation and Configuration (manage the lifecycle of a cluster: upgrade the
control plane and the nodes with kubeadm).

Walkthrough 3 showed the upgrade steps as text, because the lab's own nodes are not installed from packages. Here you
run them for real, on a two-node cluster that kubeadm built one minor version behind, from the package repository the
Kubernetes docs use. It needs internet access, for the packages and the new control plane images.

```bash
./lab kubeadm down
./lab kubeadm cluster                   # Kubernetes 1.36, built with kubeadm: about 2 minutes
```

**Where you start.** Every upgrade question starts with the versions:

```bash
# on the node: ./lab node kubeadm-cp
kubectl get nodes                       # VERSION is each node's kubelet
kubeadm version -o short
apt-mark showhold
cat /etc/apt/sources.list.d/kubernetes.list
```

The packages are held, so that a routine `apt-get upgrade` cannot move them: you lift the hold on each one as you
upgrade it on purpose. Forget, and `apt-get install -y` changes nothing and says `E: Held packages were changed and -y
was used without --allow-change-held-packages`. The repository URL contains the minor version, so it only offers 1.36 releases. The first step
of a minor upgrade is to point it at the next minor version.

**Upgrade kubeadm on the control plane node.** The order is always the same: kubeadm first, then the control plane,
then each node's kubelet, one node at a time. Pick the newest patch release of 1.37:

```bash
# on the node: ./lab node kubeadm-cp
sed -i 's|/v1.36/|/v1.37/|' /etc/apt/sources.list.d/kubernetes.list
apt-get update -q >/dev/null
apt-cache madison kubeadm | head -n 3
v=$(apt-cache madison kubeadm | awk 'NR == 1 {print $3}')
echo "upgrading to $v"
apt-mark unhold kubeadm && apt-get install -y -q kubeadm="$v" >/dev/null && apt-mark hold kubeadm
kubeadm version -o short
```

In the exam you type the version you are asked for, such as `apt-get install -y kubeadm='1.37.4-*'`.

**Plan.** `kubeadm upgrade plan` checks the cluster's health and shows the upgrades this kubeadm can do:

```bash
# on the node: ./lab node kubeadm-cp
kubeadm upgrade plan
```

It offers two: the newest patch of 1.36, and the 1.37 release that matches the kubeadm you installed. Each one lists
the control plane components it will upgrade, including etcd and CoreDNS, and the kubelets it cannot: those you
upgrade yourself, with the package manager, on each node.

**Apply.** This pulls the new images, then replaces the static Pod manifests one at a time, waiting for each component
to come back healthy. It also upgrades CoreDNS and kube-proxy, and renews the control plane certificates. It takes 2
to 3 minutes. Without `-y` it asks for confirmation:

```bash
# on the node: ./lab node kubeadm-cp
kubeadm upgrade apply "$(kubeadm version -o short)" -y 2>&1 | tail -n 3
kubectl -n kube-system rollout status deployment coredns --timeout=2m
kubectl -n kube-system rollout status daemonset kube-proxy --timeout=2m
kubectl -n kube-system get pods -o custom-columns='POD:.metadata.name,IMAGE:.spec.containers[0].image' | grep -E 'kube-|etcd|coredns'
kubectl get nodes                       # still v1.36: the kubelets have not changed yet
ls /etc/kubernetes/tmp                  # the old manifests and an etcd backup, in case you need to go back
```

**Upgrade the kubelet on the control plane node.** Drain it first, as for any maintenance, then upgrade the kubelet
and kubectl, restart the kubelet, and let Pods back on:

```bash
# on the node: ./lab node kubeadm-cp
kubectl drain kubeadm-cp --ignore-daemonsets
v=$(apt-cache madison kubelet | awk 'NR == 1 {print $3}')
apt-mark unhold kubelet kubectl && apt-get install -y -q kubelet="$v" kubectl="$v" >/dev/null && apt-mark hold kubelet kubectl
systemctl daemon-reload && systemctl restart kubelet
for i in $(seq 60); do kubectl get node kubeadm-cp -o jsonpath='{.status.nodeInfo.kubeletVersion}' 2>/dev/null | grep -q v1.37 && break; sleep 2; done
for i in $(seq 30); do kubectl uncordon kubeadm-cp 2>/dev/null && break; sleep 2; done
kubectl get nodes
```

The new kubelet restarts the control plane Pods, so the API server refuses connections for a few seconds. The first
loop waits until the kubelet reports its new version, and the second retries `uncordon` until the API server takes
it. By hand you would just run `kubectl uncordon` again. `daemon-reload` matters when the package changed the
kubelet's systemd unit. It costs nothing, so always run it.

**Upgrade the worker.** Drain it from wherever kubectl works, which here is the control plane node:

```bash
# on the node: ./lab node kubeadm-cp
kubectl drain kubeadm-worker --ignore-daemonsets
```

On the worker the steps are the same, except `kubeadm upgrade node` instead of `kubeadm upgrade apply`. On a worker it
only updates the kubelet's configuration. On an extra control plane node it would also upgrade that node's control
plane Pods.

```bash
# on the node: ./lab node kubeadm-worker
sed -i 's|/v1.36/|/v1.37/|' /etc/apt/sources.list.d/kubernetes.list
apt-get update -q >/dev/null
v=$(apt-cache madison kubeadm | awk 'NR == 1 {print $3}')
apt-mark unhold kubeadm && apt-get install -y -q kubeadm="$v" >/dev/null && apt-mark hold kubeadm
kubeadm upgrade node 2>&1 | tail -n 3
apt-mark unhold kubelet kubectl && apt-get install -y -q kubelet="$v" kubectl="$v" >/dev/null && apt-mark hold kubelet kubectl
systemctl daemon-reload && systemctl restart kubelet
```

```bash
# on the node: ./lab node kubeadm-cp
kubectl uncordon kubeadm-worker
for i in $(seq 30); do kubectl get node kubeadm-worker -o jsonpath='{.status.nodeInfo.kubeletVersion}' | grep -q v1.37 && break; sleep 2; done
kubectl get nodes
kubeadm upgrade plan 2>/dev/null | grep -E 'Cluster version|Latest version'
kubeadm certs check-expiration 2>/dev/null | grep -E '^(CERTIFICATE|admin.conf|apiserver )'
```

Both nodes report 1.37. `kubeadm upgrade apply` also renewed the control plane certificates, so they expire a year
after the upgrade, not after `kubeadm init`. A cluster that is upgraded at least once a year never lets its
certificates expire.

The steps for the exam, in one place:

```text
# Control plane node
sed -i 's|/v1.36/|/v1.37/|' /etc/apt/sources.list.d/kubernetes.list && apt-get update
apt-mark unhold kubeadm && apt-get install -y kubeadm='1.37.4-*' && apt-mark hold kubeadm
kubeadm upgrade plan
kubeadm upgrade apply v1.37.4
kubectl drain <node> --ignore-daemonsets
apt-mark unhold kubelet kubectl && apt-get install -y kubelet='1.37.4-*' kubectl='1.37.4-*' && apt-mark hold kubelet kubectl
systemctl daemon-reload && systemctl restart kubelet
kubectl uncordon <node>
# Each worker (and each extra control plane node): the same, with "kubeadm upgrade node" instead of "apply"
```

Check yourself:

1. In what order do you upgrade kubeadm, the control plane and the kubelets? And the nodes?
2. What do you change before `apt-get update` to reach a new minor version, and why?
3. What does `apt-get install` do with a package that is still held?
4. Straight after `kubeadm upgrade apply`, `kubectl get nodes` still shows the old version. Why?
5. What does `kubeadm upgrade node` do on a worker? What does it not do?
6. What does kubeadm keep in `/etc/kubernetes/tmp`?

Then practise: `./lab begin cka-21` (upgrade the control plane node with kubeadm).

Clean up:

```bash
./lab kubeadm down
```
