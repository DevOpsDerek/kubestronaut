# 5. Limit system calls with seccomp

Exam domain: System Hardening (kernel hardening tools: seccomp and AppArmor).

A container is a process on the node, and every process talks to the kernel through system calls. **seccomp** filters
those calls: a call the profile does not allow fails with `Operation not permitted`.

```bash
kubectl create namespace walk
kubectl -n walk run plain --image=busybox:1.37 --command -- sleep 3600
kubectl -n walk run confined --image=busybox:1.37 \
  --overrides='{"spec":{"securityContext":{"seccompProfile":{"type":"RuntimeDefault"}}}}' --command -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod --all --timeout=2m
kubectl -n walk exec plain -- grep Seccomp /proc/1/status
kubectl -n walk exec confined -- grep Seccomp /proc/1/status
```

`Seccomp: 0` means no filter at all; `2` means a filter is loaded. A Pod that does not ask for a profile runs
**Unconfined**, unless the kubelet sets a default. This cluster's kubelets do not:

```bash
kubectl get --raw /api/v1/nodes/kubestronaut-worker/proxy/configz | jq '.kubeletconfig.seccompDefault'
```

With `seccompDefault: true` in `/var/lib/kubelet/config.yaml` (and a kubelet restart), every Pod on that node gets
`RuntimeDefault`. The difference matters: creating a user namespace is a common first step in container escapes.

```bash
kubectl -n walk exec plain -- unshare -U true && echo "allowed: a new user namespace"
kubectl -n walk exec confined -- unshare -U true || echo "blocked by RuntimeDefault"
```

`RuntimeDefault` is the container runtime's own list (containerd's here). It blocks about 50 dangerous calls and keeps
the rest, so almost every app works with it. Pod Security's Restricted level requires `RuntimeDefault` or `Localhost`.

## Your own profile

A `Localhost` profile is a JSON file in the kubelet's seccomp directory, `/var/lib/kubelet/seccomp`, **on the node
where the Pod runs**. This one allows everything except creating directories:

```bash
# on the node: ./lab node kubestronaut-worker
mkdir -p /var/lib/kubelet/seccomp/profiles
cat > /var/lib/kubelet/seccomp/profiles/walk-no-mkdir.json <<'JSON'
{
  "defaultAction": "SCMP_ACT_ALLOW",
  "syscalls": [
    { "names": ["mkdir", "mkdirat"], "action": "SCMP_ACT_ERRNO" }
  ]
}
JSON
ls -l /var/lib/kubelet/seccomp/profiles/
```

The Pod names the file **relative to** `/var/lib/kubelet/seccomp`, and must run on that node:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: no-mkdir }
spec:
  nodeSelector: { kubernetes.io/hostname: kubestronaut-worker }
  terminationGracePeriodSeconds: 1
  securityContext:
    seccompProfile:
      type: Localhost
      localhostProfile: profiles/walk-no-mkdir.json
  containers:
  - name: app
    image: busybox:1.37
    command: [sleep, "3600"]
YAML
kubectl -n walk wait --for=condition=Ready pod/no-mkdir --timeout=2m
kubectl -n walk exec no-mkdir -- touch /tmp/file && echo "files are fine"
kubectl -n walk exec no-mkdir -- mkdir /tmp/dir || echo "mkdir is blocked"
```

The same Pod on a node without the file never starts. Learn the symptom:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: wrong-node }
spec:
  nodeSelector: { kubernetes.io/hostname: kubestronaut-worker2 }
  terminationGracePeriodSeconds: 1
  securityContext:
    seccompProfile: { type: Localhost, localhostProfile: profiles/walk-no-mkdir.json }
  containers:
  - name: app
    image: busybox:1.37
    command: [sleep, "3600"]
YAML
sleep 8
kubectl -n walk get pod wrong-node
kubectl -n walk get pod wrong-node -o jsonpath='{.status.containerStatuses[0].state.waiting.message}{"\n"}'
```

`CreateContainerError` with a message about the profile file means: wrong path, wrong node, or invalid JSON. Fix the
file on the node; the kubelet retries by itself.

| Profile setting | Meaning |
| --- | --- |
| `"defaultAction": "SCMP_ACT_ALLOW"` plus a list with `SCMP_ACT_ERRNO` | block only the listed calls |
| `"defaultAction": "SCMP_ACT_ERRNO"` plus a list with `SCMP_ACT_ALLOW` | allow only the listed calls (strictest, hard to get right) |
| `SCMP_ACT_LOG` | allow, but log the call: a way to learn what an app uses |

A container's own `securityContext.seccompProfile` overrides the Pod's.

## AppArmor

AppArmor limits files, network and capabilities per program, using profiles loaded into the node's kernel. The kind
nodes here share the Docker VM's kernel, which has no AppArmor, so read this part; on an AKS node with Ubuntu you can try
it after `kubectl debug node/<name> -it --image=busybox:1.37` and `chroot /host`.

```text
apparmor_parser -q /etc/apparmor.d/k8s-deny-write      # load the profile on EVERY node the Pod may use
aa-status | grep k8s-deny-write                        # check it is loaded, in enforce mode

# Kubernetes 1.30 and later: a field in securityContext (Pod or container)
securityContext:
  appArmorProfile:
    type: Localhost
    localhostProfile: k8s-deny-write                   # the profile's name, not a file path

# older clusters: an annotation per container
metadata:
  annotations:
    container.apparmor.security.beta.kubernetes.io/app: localhost/k8s-deny-write
```

A Pod whose profile is not loaded on its node is not started either (its status shows the AppArmor error).

Check yourself:

1. What do `Seccomp: 0` and `Seccomp: 2` in `/proc/1/status` mean?
2. A Pod asks for `localhostProfile: profiles/audit.json`. Which full path must exist, and on which node?
3. The Pod is stuck in `CreateContainerError`. Name three likely causes.
4. What is the difference between a seccomp profile and an AppArmor profile?

Then practise: `./lab begin cks-10` (custom seccomp profile, local only) and `./lab begin cks-12` (RuntimeClass).

Clean up:

```bash
kubectl delete namespace walk
```

```bash
# on the node: ./lab node kubestronaut-worker
rm /var/lib/kubelet/seccomp/profiles/walk-no-mkdir.json
```
