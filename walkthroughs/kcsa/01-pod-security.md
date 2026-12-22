# 1. Pod Security Admission in action

Exam domain: Kubernetes Security Fundamentals (Pod Security Standards and Admission).

```bash
kubectl create namespace walk
kubectl label namespace walk pod-security.kubernetes.io/warn=restricted
kubectl -n walk run loose --image=nginx:1.27      # created, but with warnings
```

Read the warnings: they list each Restricted rule the Pod breaks. Now enforce it:

```bash
kubectl label namespace walk pod-security.kubernetes.io/enforce=restricted --overwrite
kubectl -n walk run loose2 --image=nginx:1.27     # Forbidden
kubectl -n walk get pod loose                     # existing Pods are not removed
```

A Pod that meets Restricted:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: tight }
spec:
  securityContext:
    runAsNonRoot: true
    runAsUser: 10001
    seccompProfile: { type: RuntimeDefault }
  containers:
  - name: app
    image: busybox:1.37
    command: [sleep, "3600"]
    securityContext:
      allowPrivilegeEscalation: false
      capabilities: { drop: [ALL] }
      readOnlyRootFilesystem: true
YAML
kubectl -n walk wait --for=condition=Ready pod/tight --timeout=2m
kubectl -n walk exec tight -- id
kubectl -n walk exec tight -- touch /x         # read-only file system
```

Deployments are a trap: their Pods are rejected by the ReplicaSet, not by your `kubectl apply`.

```bash
kubectl -n walk create deployment trap --image=nginx:1.27
sleep 3
kubectl -n walk get deploy trap                     # 0/1 ready
kubectl -n walk events --types=Warning | tail -n 1  # the real error, on the ReplicaSet
```

Check yourself:

1. What do the three modes `enforce`, `audit` and `warn` each do?
2. Which Baseline rule would `loose` pass that Restricted fails?
3. Why should you pin `enforce-version` in production?

Clean up: `kubectl delete namespace walk`
