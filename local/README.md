# Local cluster

A three-node Kubernetes cluster in Docker, built with [kind](https://kind.sigs.k8s.io/). Each node is a
container that runs a real kubelet and containerd, and the control plane is set up by kubeadm, so its files
are where the exam has them.

```bash
./lab up local
```

## Nodes

| Node | Role |
|---|---|
| `kubestronaut-control-plane` | API server, etcd, scheduler, controller manager |
| `kubestronaut-worker`, `kubestronaut-worker2` | Workers |

`./lab node` opens a root shell on the control plane, and `./lab node kubestronaut-worker` on a worker.
Useful places on the control plane:

| Path | Contents |
|---|---|
| `/etc/kubernetes/manifests/` | Static Pods. Save a change and the kubelet restarts that component |
| `/etc/kubernetes/pki/` | Cluster certificates |
| `/var/lib/kubelet/config.yaml` | Kubelet configuration |
| `/var/log/pods/` | Container logs, readable even when the API server is down |

Commands that work there: `systemctl status kubelet`, `journalctl -u kubelet`, `crictl ps -a`,
`kubeadm certs check-expiration`.

## Reaching applications

Traefik listens on `http://localhost:9080` and `https://localhost:9443`, on this machine only. Routes are
chosen by host name, so send one:

```bash
curl -H 'Host: shop.example.com' localhost:9080/
curl -k --connect-to ::localhost:9443 https://secure.example.com/
```

A plain `404 page not found` means Traefik is working and no route matches.

`LoadBalancer` Services stay `<pending>` here because there is no cloud to provide an address.

## Choosing the network plugin

Set `LOCAL_CNI` when you create the cluster:

| Value | Result | Use it for |
|---|---|---|
| `cilium` (default) | Cilium replaces kube-proxy | Everything, including all the exercises |
| `kindnet` | kind's simple CNI, with kube-proxy | Studying kube-proxy and iptables rules |
| `none` | No CNI, so nodes stay `NotReady` | Practising installing one yourself (CKA and CKNE) |

```bash
./lab down local
LOCAL_CNI=none ./lab up local
```

After installing your own CNI, `./lab addon core` adds the remaining components. Pods use `10.244.0.0/16`.

## Stopping and starting

`./lab stop local` frees the memory and keeps everything in the cluster. `./lab start local` brings it back
in well under a minute. It also survives restarting Docker.

## Limits

- The nodes are containers sharing one kernel, so node-level kernel work (AppArmor profiles, for example)
  depends on what Docker's VM supports.
- The cluster is already built, by kind. To practise `kubeadm init`, `join` and `upgrade`, use the kubeadm
  practice nodes: `./lab kubeadm nodes` (empty) or `./lab kubeadm cluster` (built, one minor version behind). They
  run beside this cluster, need about 1 GiB of memory, and are explained in `./lab walk cka 11` and `12`. For a
  highly available control plane, `./lab kubeadm ha` makes three control plane nodes and an HAProxy load balancer in
  front of their API servers, which need about 2 GiB (`./lab walk cka 13`).
- There is no data centre network to announce routes to, so `./lab router up` adds one router (FRR, in a
  container on the nodes' Docker network) for Cilium's BGP to peer with. See `./lab walk ckne 9`.
