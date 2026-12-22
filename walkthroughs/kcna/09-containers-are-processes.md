# 9. A container is a process: images, namespaces and cgroups

Exam domain: Kubernetes Fundamentals (containerization), Container Orchestration (runtimes).

**Local cluster** for the node steps (`./lab node <name>`). On AKS, `kubectl debug node/<name> -it
--image=busybox:1.37` and `chroot /host` give you the same view.

Start one Pod with limits, on a known node:

```bash
kubectl create namespace walk
kubectl -n walk run web --image=nginx:1.27 --overrides='
{"spec":{"nodeName":"kubestronaut-worker","containers":[{"name":"web","image":"nginx:1.27",
 "resources":{"limits":{"memory":"64Mi","cpu":"250m"}}}]}}'
kubectl -n walk wait --for=condition=Ready pod/web --timeout=2m
```

## From inside, it looks like its own machine

```bash
kubectl -n walk exec web -- head -n 2 /etc/os-release     # the image's files: Debian, whatever the node runs
kubectl -n walk exec web -- hostname                      # its own host name: the Pod's name
kubectl -n walk exec web -- sh -c 'tr "\0" " " < /proc/1/cmdline; echo'   # PID 1 is nginx
```

The container has its own root file system (from the image), its own host name and its own process numbering, in
which nginx is process 1.

## From the node, it is an ordinary process

```bash
# on the node: ./lab node kubestronaut-worker
CID=$(crictl ps --name web --label io.kubernetes.pod.namespace=walk -q)
PID=$(crictl inspect "$CID" | jq -r .info.pid)
ps -o pid,user,args -p "$PID"          # the same nginx, with a normal process ID on the node
ps -o pid,args --ppid "$PID"           # and its worker processes
```

What makes it a container is how the kernel isolates it. **Namespaces** decide what the process can see:

```bash
# on the node: ./lab node kubestronaut-worker
PID=$(crictl inspect "$(crictl ps --name web --label io.kubernetes.pod.namespace=walk -q)" | jq -r .info.pid)
ls -l "/proc/$PID/ns" | awk 'NR > 1 { print $9, $11 }'
readlink "/proc/$PID/ns/net" /proc/1/ns/net      # different numbers: a network of its own
```

| Namespace | Gives the container its own |
| --- | --- |
| `pid` | process numbers (it sees only its own processes) |
| `net` | network interfaces, IP address and ports (shared by all containers in a Pod) |
| `mnt` | file system mounts (the image becomes its root) |
| `uts` | host name |
| `ipc` | shared memory |
| `cgroup` | view of the cgroup tree: its own cgroup looks like the root |
| `user` (optional) | user IDs: root inside can be an ordinary user outside |

**Control groups (cgroups)** decide how much it may use. The Pod's limits are written into the cgroup files:

```bash
# on the node: ./lab node kubestronaut-worker
PID=$(crictl inspect "$(crictl ps --name web --label io.kubernetes.pod.namespace=walk -q)" | jq -r .info.pid)
CG=$(cut -d: -f3 "/proc/$PID/cgroup")
echo "$CG"
cat "/sys/fs/cgroup$CG/memory.max"     # 67108864 bytes = 64Mi
cat "/sys/fs/cgroup$CG/cpu.max"        # 25000 out of every 100000 microseconds = 250m (a quarter of a CPU)
```

A container that uses more memory than `memory.max` is killed by the kernel (`OOMKilled`); one that wants more CPU
than `cpu.max` is slowed down (throttled), never killed.

## Images and runtimes

```bash
# on the node: ./lab node kubestronaut-worker
crictl images | grep -E 'IMAGE|nginx'
crictl inspecti nginx:1.27 | jq '.info.imageSpec.rootfs.diff_ids | length'    # number of layers
crictl inspect "$(crictl ps --name web --label io.kubernetes.pod.namespace=walk -q)" | jq -r .info.runtimeType
```

An image is a stack of read-only **layers** plus a config (command, environment, user), in the OCI format that
every runtime understands. The kubelet talks to the container runtime (here containerd) through the **CRI**; containerd
asks a low-level OCI runtime (`runc`, shown as `io.containerd.runc.v2`) to create the namespaces and cgroups and start
the process. A RuntimeClass can choose a different low-level runtime, such as gVisor or Kata Containers, for stronger
isolation.

```bash
kubectl -n walk get pod web -o jsonpath='{.status.containerStatuses[0].imageID}{"\n"}'
```

The tag `nginx:1.27` is a name; the digest (`sha256:...`) is the exact image that ran.

Check yourself:

1. Which kernel feature gives a container its own process numbers, and which one limits its memory?
2. Two containers in the same Pod can reach each other on `localhost`. Which namespace do they share?
3. What happens to a container that goes over its memory limit, and to one that wants more CPU than its limit?
4. What sits between the kubelet and the nginx process on this node, in order?

Clean up: `kubectl delete namespace walk`
