# 1. Find the control plane

Exam domain: Kubernetes Fundamentals (cluster architecture).

```bash
kubectl get nodes -o wide
kubectl get pods -n kube-system -o wide
kubectl get --raw='/readyz?verbose' | tail -n 15
kubectl api-resources | head -n 20
```

On the local cluster you will see `etcd`, `kube-apiserver`, `kube-scheduler` and `kube-controller-manager` Pods on the
control plane node, each named with `-kubestronaut-control-plane` at the end. That suffix means they are **static Pods**:
the kubelet runs them from files in `/etc/kubernetes/manifests`, and the API only shows a read-only mirror of each.

On AKS you will not see them. Microsoft runs the control plane for you, which is shared responsibility in action.

Look for:

- `cilium` Pods on every node, run by a DaemonSet. Cilium is the CNI, and here it also replaces kube-proxy.
- `coredns` Pods, run by a Deployment. CoreDNS is the cluster DNS.
- The `SHORTNAMES` and `NAMESPACED` columns of `api-resources`.

Check yourself:

1. Which component would you lose if etcd were down? (All writes, and in effect the whole API.)
2. Why does deleting a mirror Pod not stop a static Pod?
3. What does `/readyz` tell you that `kubectl get nodes` does not?
