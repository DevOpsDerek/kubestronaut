# 3. Node maintenance and cluster upgrades

Exam domain: Cluster Architecture, Installation and Configuration (upgrades with kubeadm), Workloads and Scheduling.

Before you upgrade or repair a node you empty it, and a PodDisruptionBudget decides how fast that can go. Start with
the versions, which an upgrade question always starts from:

```bash
kubectl version                     # the client and the API server
kubectl get nodes                   # VERSION is each node's kubelet
```

The version skew rules say what may run together. The kubelet may be up to three minor versions older than the API
server, never newer. `kubectl` may be one minor version either side. And the control plane moves one minor version
at a time: from 1.36 to 1.38 is two upgrades.

Now an app that must keep two Pods running, and a node to empty:

```bash
kubectl create namespace walk
kubectl -n walk create deployment web --image=registry.k8s.io/pause:3.10 --replicas=2
kubectl -n walk rollout status deployment/web --timeout=2m
kubectl -n walk create poddisruptionbudget web --selector=app=web --min-available=2
kubectl -n walk get pods -o wide
node=$(kubectl -n walk get pods -o jsonpath='{.items[0].spec.nodeName}')
echo "draining $node"
```

`cordon` only stops new Pods from landing on the node. `drain` cordons it and then evicts every Pod, through the
eviction API, which respects PodDisruptionBudgets:

```bash
kubectl cordon "$node"
kubectl get nodes                   # SchedulingDisabled
kubectl drain "$node" --ignore-daemonsets --delete-emptydir-data --timeout=30s
```

The drain gives up after 30 seconds: `Cannot evict pod as it would violate the pod's disruption budget`. With
`minAvailable: 2` and two replicas, no Pod may ever be evicted. The other Pods on the node were evicted, though, and
the DaemonSet Pods (Cilium) stayed, because `--ignore-daemonsets` tells drain to leave them. Loosen the budget and
drain again:

```bash
kubectl -n walk patch pdb web -p '{"spec":{"minAvailable":1}}'
kubectl drain "$node" --ignore-daemonsets --delete-emptydir-data --timeout=2m
kubectl -n walk get pods -o wide    # both Pods are now on other nodes
kubectl uncordon "$node"
kubectl -n walk get pods -o wide    # and they stay there: uncordon does not move Pods back
```

On a real cluster you would now do the maintenance, such as the upgrade below, between `drain` and `uncordon`.

**Plan an upgrade.** `kubeadm` on the control plane node shows what it can upgrade to, and how long the cluster's
certificates have left (an upgrade renews them):

```bash
# on the node: ./lab node kubestronaut-control-plane
kubeadm upgrade plan 2>/dev/null | sed -n '/^Upgrade to/,/kubeadm upgrade apply/p'
kubeadm certs check-expiration 2>/dev/null | head -n 16
```

The lab cluster's nodes are not installed from packages, so run the upgrade itself in walkthrough 12, on the kubeadm
practice nodes. The order matters: kubeadm first, then the control plane, then each node's kubelet, one node at a
time:

```text
# On the control plane node. For a new minor version, first change the version in the package repository:
#   /etc/apt/sources.list.d/kubernetes.list  ->  https://pkgs.k8s.io/core:/stable:/v1.38/deb/
apt-get update && apt-cache madison kubeadm             # which versions are available
apt-mark unhold kubeadm && apt-get install -y kubeadm='1.38.1-*' && apt-mark hold kubeadm
kubeadm upgrade plan
kubeadm upgrade apply v1.38.1                           # on other control plane nodes: kubeadm upgrade node
kubectl drain <node> --ignore-daemonsets                # from wherever kubectl works
apt-mark unhold kubelet kubectl && apt-get install -y kubelet='1.38.1-*' kubectl='1.38.1-*' && apt-mark hold kubelet kubectl
systemctl daemon-reload && systemctl restart kubelet
kubectl uncordon <node>

# On each worker: the same, but with "kubeadm upgrade node" instead of "kubeadm upgrade apply".
```

Check yourself:

1. The cluster runs 1.36 and must reach 1.38. How many upgrades is that, and why?
2. A drain stops with `Cannot evict pod as it would violate the pod's disruption budget`. What are your choices?
3. What does `drain` do that `cordon` does not?
4. On each node, what do you upgrade first: kubeadm, the kubelet or the control plane Pods? And last?
5. Why does `drain` need `--ignore-daemonsets`?

Then practise: `./lab begin cka-16` (drain a node for maintenance), then walkthrough 12 and `./lab begin cka-21` (a real
upgrade with kubeadm).

Clean up:

```bash
kubectl uncordon kubestronaut-worker kubestronaut-worker2
kubectl delete namespace walk
```
