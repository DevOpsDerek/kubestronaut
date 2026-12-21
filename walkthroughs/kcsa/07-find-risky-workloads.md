# 7. Find risky workloads already running

Exam domain: Threat Model, Platform Security (posture).

These queries work on any cluster. They show system Pods that need privileges, which is expected, and should show
nothing from ordinary apps.

```bash
# Privileged containers
kubectl get pods -A -o jsonpath='{range .items[*]}{.metadata.namespace}/{.metadata.name}{"\t"}{.spec.containers[*].securityContext.privileged}{"\n"}{end}' | grep true

# Host namespaces
kubectl get pods -A -o jsonpath='{range .items[*]}{.metadata.namespace}/{.metadata.name}{"\t"}net={.spec.hostNetwork} pid={.spec.hostPID}{"\n"}{end}' | grep true

# hostPath volumes
kubectl get pods -A -o jsonpath='{range .items[*]}{.metadata.namespace}/{.metadata.name}{"\t"}{.spec.volumes[*].hostPath.path}{"\n"}{end}' | awk -F'\t' '$2 != ""'

# Pods running as the default ServiceAccount
kubectl get pods -A -o jsonpath='{range .items[*]}{.metadata.namespace}/{.metadata.name}{"\t"}{.spec.serviceAccountName}{"\n"}{end}' | awk -F'\t' '$2 == "default"'

# Images without a digest or with the latest tag
kubectl get pods -A -o jsonpath='{range .items[*]}{range .spec.containers[*]}{.image}{"\n"}{end}{end}' | sort -u | grep -vE '@sha256:' | head
```

For each result, ask: does this workload really need it? Cilium needs host networking and privileges because it is
the network. An ordinary web app does not.

Now the namespaces' Pod Security labels:

```bash
kubectl get namespaces -L pod-security.kubernetes.io/enforce
```

If the Trivy operator is installed (`./lab addon trivy`), it does this for you:

```bash
kubectl get configauditreports -A | head
```

Check yourself:

1. Which Pod Security level forbids each of the findings above?
2. Why is a DaemonSet with hostPath `/` a favourite target for attackers?
3. Which tool could stop new workloads like these at admission?
