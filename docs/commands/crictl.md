# crictl: the container runtime on a node

`crictl` talks to the node's container runtime (containerd or CRI-O) through the Container Runtime Interface,
the same interface the kubelet uses. Use it **on a node** when `kubectl` cannot help: the API server is down, a
static Pod will not start, or you need a container's process ID. Used in the CKA and CKS.

Get onto a node first: `ssh NODE` in the exam, or `docker exec -it kubestronaut-control-plane bash` in this lab.
Most commands need root (`sudo -i`).

## Containers and Pods

| Command | What it does |
|---|---|
| `crictl ps` | Running containers: ID, image, state, name, attempt count and Pod ID. |
| `crictl ps -a` | Includes exited containers. A control plane component that keeps exiting shows up here with a rising ATTEMPT count. |
| `crictl ps --name kube-apiserver` | Filters by container name. `-q` prints only IDs, for scripts. |
| `crictl pods` | Pod sandboxes on this node. `--name`, `--namespace` and `--label app=web` filter them. |
| `crictl logs CONTAINER_ID` | The container's output. Works when the API server is down, so this is how you read a crashing `kube-apiserver`'s errors. `--tail=20`, `-f`. Use `crictl ps -a` to find the ID of the exited attempt. |
| `crictl inspect CONTAINER_ID` | Full details as JSON: the command, mounts, environment, and the process ID (`.info.pid`). Pipe to `jq`: `crictl inspect ID \| jq .info.pid`. |
| `crictl inspectp POD_ID` | The same for a Pod sandbox, including its network namespace path and IP. |
| `crictl exec -it CONTAINER_ID sh` | Runs a command in a container, like `kubectl exec`. |
| `crictl stats` | CPU and memory per container on this node. |
| `crictl stop ID` / `crictl rm ID` | Stops or removes a container. The kubelet recreates containers that belong to Pods it manages. |
| `crictl rmp POD_ID` | Removes a Pod sandbox. |

## Images

| Command | What it does |
|---|---|
| `crictl images` | Images on this node, with tags and sizes. `--digests` adds digests. |
| `crictl pull IMAGE` | Pulls an image onto this node (useful to test registry access from the node itself). |
| `crictl rmi IMAGE` | Removes an image. `crictl rmi --prune` removes all unused images, freeing disk space. |
| `crictl inspecti IMAGE` | Image details, such as its user and entrypoint. |

## Runtime

| Command | What it does |
|---|---|
| `crictl info` | Runtime status and config, including the CNI config it found. A "NetworkReady=false" message means no working CNI. |
| `crictl version` | The runtime's name and version. |
| `cat /etc/crictl.yaml` | Which runtime socket crictl uses, such as `unix:///run/containerd/containerd.sock`. Set it with `crictl config --set runtime-endpoint=unix:///run/containerd/containerd.sock`. |

## Common tasks

Find why the API server is down:

```bash
crictl ps -a --name kube-apiserver          # is it exiting?
crictl logs $(crictl ps -a --name kube-apiserver -q | head -1) 2>&1 | tail -20
journalctl -u kubelet --since "5 min ago" | grep -i apiserver   # the kubelet's view, for manifest errors
```

Map a container to its process on the node (for `nsenter`, `ps`, `/proc` or runtime security tasks):

```bash
crictl ps --name web -q                     # container ID
crictl inspect ID | jq .info.pid            # its main process ID on the node
ps -o user,pid,comm -p PID                  # who it runs as
```

Find which Pod a process belongs to: get the container ID from `/proc/PID/cgroup` (the long hex string), then
`crictl inspect ID | jq -r '.status.labels["io.kubernetes.pod.name"]'`.

## Related tools

- `ctr` is containerd's own low-level client. Kubernetes images live in its `k8s.io` namespace:
  `ctr -n k8s.io images ls`, and `ctr -n k8s.io images import image.tar` loads an image from a file.
- `nerdctl` is a Docker-compatible client for containerd, if installed.
- `docker` is not used by Kubernetes nodes any more (dockershim was removed in 1.24), so do not expect it there.
