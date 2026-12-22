# 8. Requests, limits, quotas and LimitRanges

Exam domain: Application Environment, Configuration and Security (requests, limits and quotas).

A **request** is what the scheduler reserves for a container; a **limit** is the most it may use. Too much memory
gets the container killed, too much CPU only slows it down. Together they decide a Pod's quality of service class,
which decides who is evicted first when a node runs short:

```bash
kubectl create namespace walk
kubectl -n walk run besteffort --image=registry.k8s.io/pause:3.10
kubectl -n walk run burstable --image=registry.k8s.io/pause:3.10 \
  --overrides='{"spec":{"containers":[{"name":"burstable","image":"registry.k8s.io/pause:3.10","resources":{"requests":{"cpu":"50m","memory":"32Mi"}}}]}}'
kubectl -n walk run guaranteed --image=registry.k8s.io/pause:3.10 \
  --overrides='{"spec":{"containers":[{"name":"guaranteed","image":"registry.k8s.io/pause:3.10","resources":{"requests":{"cpu":"100m","memory":"64Mi"},"limits":{"cpu":"100m","memory":"64Mi"}}}]}}'
kubectl -n walk get pods -o custom-columns=NAME:.metadata.name,QOS:.status.qosClass
```

| Class | When | Evicted |
|---|---|---|
| `BestEffort` | No requests or limits at all | First |
| `Burstable` | Some requests or limits, but not equal for every container | Next |
| `Guaranteed` | Every container has CPU and memory limits equal to its requests | Last |

**Quotas.** A ResourceQuota caps the total for a namespace. Once a quota covers requests or limits, every new Pod
must state them, or it is refused:

```bash
kubectl -n walk create quota team --hard=pods=5,requests.cpu=500m,requests.memory=256Mi,limits.memory=512Mi
kubectl -n walk describe quota team                  # what is used so far
kubectl -n walk run plain --image=registry.k8s.io/pause:3.10
```

`must specify limits.memory, requests.cpu, requests.memory`. A **LimitRange** fills in defaults for containers that
state nothing, and can set a minimum and maximum per container:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: LimitRange
metadata: { name: defaults }
spec:
  limits:
  - type: Container
    defaultRequest: { cpu: 50m, memory: 32Mi }   # the default requests
    default: { memory: 64Mi }                    # the default limits
    max: { memory: 256Mi }
YAML
kubectl -n walk run plain --image=registry.k8s.io/pause:3.10
kubectl -n walk get pod plain -o jsonpath='{.spec.containers[0].resources}{"\n"}'
kubectl -n walk run greedy --image=registry.k8s.io/pause:3.10 \
  --overrides='{"spec":{"containers":[{"name":"greedy","image":"registry.k8s.io/pause:3.10","resources":{"limits":{"memory":"1Gi"}}}]}}'
```

`plain` was given the defaults; `greedy` was refused, because 1Gi is above the maximum. Both checks happen when the
Pod is created, so a LimitRange does not change Pods that already exist.

**The trap.** A Deployment that runs into a quota looks healthy, with no error, and simply has no Pods:

```bash
kubectl -n walk create deployment many --image=registry.k8s.io/pause:3.10 --replicas=3
sleep 5
kubectl -n walk get deployment many                    # 1/3 ready, and it stays that way
kubectl -n walk describe quota team | grep pods
kubectl -n walk describe replicaset -l app=many | grep -A4 Events | tail -n 2
```

The Deployment creates a ReplicaSet, and the ReplicaSet creates Pods. The quota refuses them, so the reason is in the
**ReplicaSet's** events: `exceeded quota: team, requested: pods=1, used: pods=5, limited: pods=5`.

Free some room: the ReplicaSet keeps retrying, so deleting a Pod would only hand its place to `many`. Delete the
Deployment instead.

**Memory over the limit.** The kernel kills the process, and the container restarts:

```bash
kubectl -n walk delete deployment many
kubectl -n walk wait --for=delete pod -l app=many --timeout=1m      # Pods count against the quota until they are gone
kubectl -n walk run hog --image=busybox:1.37 \
  --overrides='{"spec":{"containers":[{"name":"hog","image":"busybox:1.37","command":["sh","-c","head -c 200m /dev/zero | tail"],"resources":{"requests":{"cpu":"50m","memory":"32Mi"},"limits":{"memory":"64Mi"}}}]}}'
sleep 15
kubectl -n walk get pod hog -o jsonpath='{.status.containerStatuses[0].lastState.terminated.reason}{"\n"}'   # OOMKilled
kubectl -n walk top pods 2>/dev/null || echo "metrics show up about a minute after a Pod starts"
```

Check yourself:

1. Which QoS class does a Pod get with requests but no limits?
2. A quota limits `requests.cpu`. What happens to a new Pod that sets no CPU request, with and without a LimitRange?
3. A Deployment shows `0/3` and no Pods exist. Where do you look?
4. What happens when a container goes over its CPU limit, and over its memory limit?

Then practise: `./lab begin ckad-07` (quotas and default limits) and `ckad-02` (probes and resources).

Clean up: `kubectl delete namespace walk`
