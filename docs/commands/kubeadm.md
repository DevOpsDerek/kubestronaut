# kubeadm: build, upgrade and maintain clusters

`kubeadm` creates and upgrades clusters, and manages their certificates and join tokens. CKA tasks often ask you
to upgrade a control plane or worker by one minor version, join a node, or renew certificates.

kind runs kubeadm for you, so practise on the lab's **kubeadm practice nodes** instead: bare nodes where you run
every command on this page yourself. `./lab kubeadm nodes` creates two empty ones, `./lab kubeadm cluster` creates
them already built, one minor version behind, and `./lab kubeadm ha` creates three control plane nodes behind a load
balancer. Walkthrough `./lab walk cka 11` builds a cluster, `./lab walk cka 12` upgrades one, and `./lab walk cka 13`
builds a highly available control plane. Exercises `cka-20` (join a node), `cka-21` (upgrade the control plane),
`cka-22` (add control plane nodes) and `cka-23` (install a Pod network) grade you.

## Everyday commands

| Command | What it does |
|---|---|
| `kubeadm version` | The installed kubeadm version. |
| `kubeadm token create --print-join-command` | Creates a new bootstrap token and prints the full `kubeadm join` command for adding a node. Tokens expire after 24 hours by default. |
| `kubeadm token list` | Existing bootstrap tokens. |
| `openssl x509 -pubkey -noout -in /etc/kubernetes/pki/ca.crt \| openssl pkey -pubin -outform der \| sha256sum` | The `--discovery-token-ca-cert-hash` for a join command: a hash of the CA's public key, which lets a new node check it reached the right API server. |
| `kubeadm config images list` / `pull` | The control plane images kubeadm needs. Pulling them first makes `init` faster. |
| `kubeadm reset` | Undoes `kubeadm init` or `kubeadm join` on this node. |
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

If you forget `apt-mark unhold`, `apt-get install -y` changes nothing and says `E: Held packages were changed and -y
was used without --allow-change-held-packages`. Right after a kubelet restart on a control plane node, the API server
may refuse connections for a few seconds while the kubelet restarts the control plane Pods.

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
| `/etc/default/kubelet` | Extra kubelet flags you set, in `KUBELET_EXTRA_ARGS`. The kubelet package owns this file. |
| `/etc/kubernetes/tmp/` | Backups `kubeadm upgrade apply` made: the old static Pod manifests and an etcd data copy. |

## Creating a cluster (for reference)

```bash
kubeadm init --pod-network-cidr=10.244.0.0/16 --kubernetes-version v1.37.1
mkdir -p ~/.kube && cp /etc/kubernetes/admin.conf ~/.kube/config
# install a CNI, then on each worker run the printed 'kubeadm join ...' command
kubeadm reset                                 # undoes init or join on a node
```

- `--pod-network-cidr` must match what the CNI expects (Flannel: `10.244.0.0/16`; Calico's default pool:
  `192.168.0.0/16`). Nodes stay `NotReady` and CoreDNS `Pending` until a CNI is installed.
- On a cluster built with another Pod CIDR, change the CNI's configuration before you apply it: for Flannel, the
  `Network` in the `net-conf.json` of its manifest's ConfigMap. Otherwise flanneld exits with `subnet
  "10.244.0.0/16" specified in the flannel net config doesn't contain "10.32.1.0/24" PodCIDR`. The cluster's CIDR is
  `podSubnet` in `kubectl -n kube-system get configmap kubeadm-config -o yaml`. Practise it in `cka-23`.
- Without `--kubernetes-version`, kubeadm asks dl.k8s.io for the newest patch release of its own minor version, and
  pulls those images.
- For more control plane nodes later, add `--control-plane-endpoint=<load balancer>:6443 --upload-certs` now. It
  goes into the API server's certificate and the kubeconfigs that people and workers use. See the next section.

Prerequisites on every node: a container runtime, swap off (or configured), `br_netfilter` loaded and
`net.ipv4.ip_forward=1`.

## A highly available control plane

Three or five control plane nodes behind a load balancer, or a DNS name that covers all of them. With stacked etcd,
the usual kind, each of them also runs an etcd member.

```bash
# The first node:
kubeadm init --control-plane-endpoint=<load balancer>:6443 --upload-certs --pod-network-cidr=10.244.0.0/16
# Each further control plane node, as root, one at a time: the first of the two join commands init printed.
kubeadm join <load balancer>:6443 --token <token> --discovery-token-ca-cert-hash sha256:<hash> \
    --control-plane --certificate-key <key>
```

| Command | What it does |
|---|---|
| `kubeadm init ... --upload-certs` | Stores the CAs (cluster, etcd, front proxy) and the ServiceAccount key pair in the Secret `kube-system/kubeadm-certs`, encrypted with the certificate key it prints. The Secret is deleted after two hours. |
| `kubeadm init phase upload-certs --upload-certs` | Run on a control plane node: uploads them again and prints a new certificate key. Use it after the two hours, or when `init` ran without `--upload-certs`. |
| `kubeadm token create --print-join-command --certificate-key <key>` | Prints the join command for a control plane node: a worker's command plus `--control-plane --certificate-key <key>`. |
| `etcdctl member list -w table` | The etcd members, one per control plane node with stacked etcd. |
| `etcdctl endpoint status --cluster -w table` | Which member leads (`IS LEADER`), and the raft term, which goes up at each election. |
| `kubectl -n kube-system get lease` | A Lease per API server, and the `HOLDER` of `kube-controller-manager` and `kube-scheduler`: the one instance of each that acts. |

- In a configuration file the endpoint is `controlPlaneEndpoint`, in the ClusterConfiguration. `--upload-certs` may
  be given with `--config`.
- kubeadm refuses to add a control plane node to a cluster built without an endpoint, and the endpoint is in the API
  server's certificate, so set it at `init`.
- `admin.conf` uses the endpoint. On a control plane node, the kubelet, controller manager and scheduler use that
  node's own API server.
- etcd needs a majority: three members survive the loss of one, five survive two. Without a majority, every API
  server fails `/readyz`, so a load balancer that checks it stops using them. They fail `/livez` too, so the kubelet
  restarts them.

Practise on `./lab kubeadm ha`: walkthrough `./lab walk cka 13`, and exercise `cka-22`.
