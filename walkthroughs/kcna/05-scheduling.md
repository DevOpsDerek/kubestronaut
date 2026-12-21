# 5. Scheduling: requests, taints and affinity

Exam domain: Kubernetes Fundamentals (scheduling).

```bash
kubectl create namespace walk
kubectl describe nodes | grep -A6 'Allocatable:'
kubectl describe nodes | grep Taints
```

A Pod that asks for far more than any node has:

```bash
kubectl -n walk run big --image=nginx:1.27 --overrides='{"spec":{"containers":[{"name":"big","image":"nginx:1.27","resources":{"requests":{"cpu":"64"}}}]}}'
kubectl -n walk get pod big
kubectl -n walk describe pod big | tail -n 3      # FailedScheduling: Insufficient cpu
```

Taint a worker and see where new Pods go. Use a worker node name from `kubectl get nodes`:

```bash
NODE=$(kubectl get nodes -o name | grep -v control-plane | head -n 1 | cut -d/ -f2)
kubectl taint node "$NODE" walk=yes:NoSchedule
kubectl -n walk create deployment spread --image=nginx:1.27 --replicas=4
kubectl -n walk get pods -l app=spread -o wide     # none on the tainted node
kubectl taint node "$NODE" walk=yes:NoSchedule-     # remove the taint again
```

Check yourself:

1. Does the scheduler use requests or actual use? Why?
2. What would a toleration for `walk=yes:NoSchedule` do, and what would it not do?
3. Which QoS class did the `spread` Pods get? (`kubectl -n walk get pod -l app=spread -o jsonpath='{.items[0].status.qosClass}'`)

Clean up: `kubectl delete namespace walk`
