# kubeadm: build, upgrade and maintain clusters

`kubeadm` creates and upgrades clusters, and manages their certificates and join tokens. CKA tasks often ask you
to upgrade a control plane or worker by one minor version, or to renew certificates. This lab's kind cluster
is built by kubeadm too, but kind nodes cannot be upgraded in place: practise upgrades on virtual machines or a
hosted playground.

## Everyday commands

| Command | What it does |
|---|---|
| `kubeadm version` | The installed kubeadm version. |
| `kubeadm token create --print-join-command` | Creates a new bootstrap token and prints the full `kubeadm join` command for adding a node. Tokens expire after 24 hours by default. |
| `kubeadm token list` | Existing bootstrap tokens. |
| `kubeadm certs check-expiration` | Every control plane certificate with its expiry date. |
| `kubeadm certs renew all` | Renews them all (one year by default). Then restart the control plane static Pods so they load the new files, for example by moving each manifest out of `/etc/kubernetes/manifests` and back. Copy the new `admin.conf` to `~/.kube/config`. |
| `kubeadm kubeconfig user --client-name=jane --org=dev` | Prints a kubeconfig with a new client certificate signed by the cluster CA. |
| `kubeadm config print init-defaults` | A sample configuration file with all defaults. |
| `kubectl -n kube-system get cm kubeadm-config -o yaml` | The cluster's stored kubeadm configuration (ClusterConfiguration). |

## Upgrade a control plane node (one minor version)

Packages come from `pkgs.k8s.io`, which has **one repository per minor version**: first point apt at the new
minor version, for example in `/etc/apt/sources.list.d/kubernetes.list` change `v1.36` to `v1.37`.

```bash
apt-get update
apt-cache madison kubeadm                     # list available versions, such as 1.37.1-1.1
apt-mark unhold kubeadm && apt-get install -y kubeadm=1.37.1-1.1 && apt-mark hold kubeadm
kubeadm version
kubeadm upgrade plan                          # what can be upgraded, and to which version
kubeadm upgrade apply v1.37.1                 # first control plane node only
kubectl drain CONTROLPLANE --ignore-daemonsets
apt-mark unhold kubelet kubectl && apt-get install -y kubelet=1.37.1-1.1 kubectl=1.37.1-1.1 && apt-mark hold kubelet kubectl
systemctl daemon-reload && systemctl restart kubelet
kubectl uncordon CONTROLPLANE
```

On any **other** control plane node use `kubeadm upgrade node` instead of `upgrade apply`.

## Upgrade a worker node

```bash
kubectl drain WORKER --ignore-daemonsets --delete-emptydir-data   # from a machine with kubectl access
ssh WORKER
# point apt at the new minor version, as above
apt-get update
apt-mark unhold kubeadm && apt-get install -y kubeadm=1.37.1-1.1 && apt-mark hold kubeadm
kubeadm upgrade node                          # updates the kubelet configuration
apt-mark unhold kubelet kubectl && apt-get install -y kubelet=1.37.1-1.1 kubectl=1.37.1-1.1 && apt-mark hold kubelet kubectl
systemctl daemon-reload && systemctl restart kubelet
exit
kubectl uncordon WORKER
```

Upgrade one minor version at a time, control plane first, then workers. `kubectl get nodes` shows each node's
kubelet version when you finish.

## Files kubeadm creates

| Path | What it is |
|---|---|
| `/etc/kubernetes/manifests/` | Static Pod manifests for etcd, the API server, controller manager and scheduler. The kubelet runs whatever is here. |
| `/etc/kubernetes/pki/` | The cluster CA and component certificates. `ca.key` can sign anything: protect it. |
| `/etc/kubernetes/admin.conf` | An administrator kubeconfig. `super-admin.conf` bypasses RBAC (kubeadm 1.29+). |
| `/etc/kubernetes/kubelet.conf` | The kubelet's kubeconfig. |
| `/etc/kubernetes/scheduler.conf`, `controller-manager.conf` | Those components' kubeconfigs. |
| `/var/lib/kubelet/config.yaml` | The kubelet's configuration (see the systemd guide). |
| `/var/lib/kubelet/kubeadm-flags.env` | Extra kubelet flags kubeadm sets. |

## Creating a cluster (for reference)

```bash
kubeadm init --pod-network-cidr=10.244.0.0/16 --kubernetes-version v1.37.1
mkdir -p ~/.kube && cp /etc/kubernetes/admin.conf ~/.kube/config
# install a CNI, then on each worker run the printed 'kubeadm join ...' command
kubeadm reset                                 # undoes init or join on a node
```

Prerequisites on every node: a container runtime, swap off (or configured), `br_netfilter` loaded and
`net.ipv4.ip_forward=1`.
