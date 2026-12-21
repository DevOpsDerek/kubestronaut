# 8. Who may do what: RBAC basics

Exam domain: Kubernetes Fundamentals, Container Orchestration (security).

```bash
kubectl create namespace walk
kubectl -n walk create serviceaccount reader
kubectl -n walk create role pod-reader --verb=get,list,watch --resource=pods
kubectl -n walk create rolebinding reader --role=pod-reader --serviceaccount=walk:reader
kubectl auth can-i list pods -n walk --as=system:serviceaccount:walk:reader
kubectl auth can-i delete pods -n walk --as=system:serviceaccount:walk:reader
kubectl auth can-i list pods -n default --as=system:serviceaccount:walk:reader
kubectl auth can-i --list -n walk --as=system:serviceaccount:walk:reader | head
```

Use the ServiceAccount's own token, as a Pod would:

```bash
TOKEN=$(kubectl -n walk create token reader --duration=10m)
kubectl --token="$TOKEN" -n walk get pods
kubectl --token="$TOKEN" -n walk get secrets      # Forbidden
```

Look at the built-in roles:

```bash
kubectl get clusterroles view edit admin cluster-admin
kubectl describe clusterrole view | grep -i secrets || echo "view cannot read Secrets"
```

Check yourself:

1. Why did the same ServiceAccount get "no" in the `default` namespace?
2. What would you change to give it read access in every namespace?
3. Can an RBAC rule deny an action?

Clean up: `kubectl delete namespace walk`
