# 3. Deployments, ReplicaSets and rollbacks

Exam domain: Kubernetes Fundamentals, Cloud Native Application Delivery.

```bash
kubectl create namespace walk
kubectl -n walk create deployment web --image=nginx:1.27 --replicas=3
kubectl -n walk rollout status deployment/web
kubectl -n walk get deploy,rs,pods --show-labels
kubectl -n walk set image deployment/web nginx=nginx:1.28
kubectl -n walk rollout status deployment/web
kubectl -n walk get rs
kubectl -n walk rollout history deployment/web
kubectl -n walk rollout undo deployment/web
kubectl -n walk get rs
```

Notice:

- The Deployment owns ReplicaSets, and each ReplicaSet owns Pods. `kubectl describe pod` shows `Controlled By`.
- The image change created a **new** ReplicaSet and scaled the old one down to 0. The old one is kept for rollbacks.
- `rollout undo` scaled the old ReplicaSet back up, without creating a third one.

Delete a Pod and watch it come back:

```bash
kubectl -n walk delete pod -l app=web --wait=false; kubectl -n walk get pods -w
```

Check yourself:

1. Why does scaling with `kubectl scale` not create a new ReplicaSet?
2. What do `maxSurge` and `maxUnavailable` control? (`kubectl -n walk get deploy web -o yaml | grep -A3 rollingUpdate`)
3. In GitOps, why would you change the image in Git instead of with `kubectl set image`?

Clean up: `kubectl delete namespace walk`
