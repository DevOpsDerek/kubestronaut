# 3. Spot risky RBAC

Exam domain: Kubernetes Threat Model (privilege escalation), Security Fundamentals (authorization).

```bash
kubectl get clusterrolebindings -o wide | grep -E 'cluster-admin|system:masters'
kubectl auth can-i --list --as=system:serviceaccount:default:default | head
kubectl get clusterrolebindings,rolebindings -A -o wide | grep -E 'system:(anonymous|unauthenticated)'
```

Create a role that looks harmless but is not:

```bash
kubectl create namespace walk
kubectl -n walk create serviceaccount ci
kubectl -n walk create role deployer --verb=create,get,list --resource=pods,deployments
kubectl -n walk create rolebinding ci --role=deployer --serviceaccount=walk:ci
kubectl -n walk create secret generic prod-db --from-literal=password=hunter2
kubectl auth can-i get secrets -n walk --as=system:serviceaccount:walk:ci      # no
```

`ci` cannot read Secrets, but it can create a Pod that mounts one:

```bash
kubectl -n walk apply --as=system:serviceaccount:walk:ci -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: sneaky }
spec:
  restartPolicy: Never
  containers:
  - { name: c, image: busybox:1.37, command: [cat, /s/password], volumeMounts: [{ name: s, mountPath: /s }] }
  volumes: [{ name: s, secret: { secretName: prod-db } }]
YAML
sleep 10; kubectl -n walk logs sneaky        # prints the password
```

That is why "create pods" counts as access to every Secret and ServiceAccount in the namespace.

Other permissions to look for in a review: `escalate`, `bind`, `impersonate`, `nodes/proxy`, `pods/exec`, wildcards
(`*`), and anything bound to `system:authenticated`.

Check yourself:

1. Which two controls together would have stopped `sneaky`? (Narrower RBAC, and an admission policy on what Pods may mount.)
2. Why is a ClusterRoleBinding to `system:authenticated` dangerous?
3. What does the verb `bind` allow that RBAC normally prevents?

Clean up: `kubectl delete namespace walk`
