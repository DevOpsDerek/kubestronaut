# 5. What a container is allowed to do

Exam domain: Cluster Component Security (container runtime), Security Fundamentals (security context).

The namespace is labelled privileged on purpose, so that Pod Security does not get in the way of the comparison.

```bash
kubectl create namespace walk
kubectl label namespace walk pod-security.kubernetes.io/enforce=privileged
kubectl -n walk run default --image=busybox:1.37 -- sleep 3600
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: locked }
spec:
  securityContext: { runAsUser: 10001, runAsNonRoot: true, seccompProfile: { type: RuntimeDefault } }
  containers:
  - name: c
    image: busybox:1.37
    command: [sleep, "3600"]
    securityContext: { allowPrivilegeEscalation: false, capabilities: { drop: [ALL] }, readOnlyRootFilesystem: true }
YAML
kubectl -n walk wait --for=condition=Ready pod/default pod/locked --timeout=2m
```

Compare the two:

```bash
for p in default locked; do
  echo "== $p"; kubectl -n walk exec $p -- id
  kubectl -n walk exec $p -- grep -E 'CapEff|NoNewPrivs|Seccomp:' /proc/1/status
done
```

`CapEff` is the set of effective capabilities as a hex mask: the default Pod has several, the locked one has none.
`NoNewPrivs: 1` comes from `allowPrivilegeEscalation: false`, and `Seccomp: 2` means a filter is active.

Try a few things as each:

```bash
kubectl -n walk exec default -- touch /etc/x && echo "default can write"
kubectl -n walk exec locked -- touch /etc/x || echo "locked cannot write"
kubectl -n walk exec default -- chown 1 /tmp && echo "default can chown (CAP_CHOWN)"
kubectl -n walk exec locked -- chown 1 /tmp || echo "locked cannot chown"
```

Check yourself:

1. Which setting makes the root file system read-only, and how would the app write temporary files?
2. Why is running as root inside a container a risk if the container escapes?
3. What would `privileged: true` add on top of the default Pod?

Clean up: `kubectl delete namespace walk`
