# CKA cheat sheet

Hands-on. Domains: troubleshooting 30%, architecture and installation 25%, networking 20%, workloads 15%,
storage 10%. Practise: `./lab list cka`, walkthroughs `./lab walk cka`. See the [CKAD sheet](ckad.md) for `kubectl`
speed and workloads.

## Where things are

| Path | Contents |
|---|---|
| `/etc/kubernetes/manifests/` | Static Pods: API server, etcd, scheduler, controller manager |
| `/etc/kubernetes/*.conf` | Kubeconfigs, including `admin.conf` |
| `/etc/kubernetes/pki/` | Certificates (`etcd/` below it for etcd) |
| `/var/lib/kubelet/config.yaml` | Kubelet configuration |
| `/etc/cni/net.d/`, `/opt/cni/bin/` | CNI configuration and plugins |
| `/var/log/pods/`, `/var/log/containers/` | Logs, available without the API server |

## Troubleshooting order

**A node is NotReady**

```bash
kubectl describe node <n>                      # Conditions and Taints
ssh <n>                                        # in this lab: ./lab node <n>
systemctl status kubelet containerd
journalctl -u kubelet --no-pager | tail -30
systemctl daemon-reload && systemctl restart kubelet
```

**The API server is down**

```bash
crictl ps -a | grep -E 'apiserver|etcd'
crictl logs <id>
ls /etc/kubernetes/manifests/                  # look for a recent edit or typo
journalctl -u kubelet | grep -i manifest       # YAML that cannot be parsed
```

**A Pod is unhealthy**

| Status | Look at |
|---|---|
| Pending | `describe`: resources, taints, affinity, unbound claim. No events at all: the scheduler |
| ImagePullBackOff | Image name and tag, registry credentials |
| CreateContainerConfigError | Missing ConfigMap, Secret or key |
| CrashLoopBackOff | `logs --previous`, command, probes, memory limit |
| ContainerCreating for long | Volume mounts, CNI |
| Running but no traffic | Readiness, Service selector, `targetPort` |

**A Service does not answer**

```bash
kubectl get endpointslices -l kubernetes.io/service-name=<svc>    # empty: selector or readiness
kubectl run t --rm -it --restart=Never --image=busybox -- wget -qO- -T 3 <svc>.<ns>
kubectl run d --rm -it --restart=Never --image=busybox -- nslookup <svc>.<ns>.svc.cluster.local
kubectl -n kube-system logs -l k8s-app=kube-dns
kubectl get netpol -A
```

## kubeadm

```bash
kubeadm init --pod-network-cidr=10.244.0.0/16
mkdir -p ~/.kube && cp /etc/kubernetes/admin.conf ~/.kube/config
kubectl apply -f <cni-manifest>
kubeadm token create --print-join-command
kubeadm certs check-expiration
```

Highly available: add `--control-plane-endpoint=<load-balancer>:6443 --upload-certs` to `init`, and join further
control planes with `--control-plane --certificate-key <key>`, one at a time. The uploaded certificates last two
hours. After that, on a control plane node:

```bash
kubeadm init phase upload-certs --upload-certs                        # prints a new certificate key
kubeadm token create --print-join-command --certificate-key <key>     # the control plane join command
```

**Upgrade**, one minor version at a time, control plane first:

```bash
# Point the package repository at the new minor version, then on the first control plane:
sed -i 's|/v1.36/|/v1.37/|' /etc/apt/sources.list.d/kubernetes.list
apt-get update && apt-cache madison kubeadm
apt-get install -y kubeadm='1.37.x-*'
kubeadm upgrade plan
kubeadm upgrade apply v1.37.x                  # other nodes: kubeadm upgrade node
kubectl drain <node> --ignore-daemonsets --delete-emptydir-data
apt-get install -y kubelet='1.37.x-*' kubectl='1.37.x-*'
systemctl daemon-reload && systemctl restart kubelet
kubectl uncordon <node>
```

If the packages are held, run `apt-mark unhold` first and `apt-mark hold` afterwards. Forget, and `apt-get install
-y` changes nothing: `E: Held packages were changed and -y was used without --allow-change-held-packages`.

Practise both for real on the kubeadm practice nodes: `./lab walk cka 11` builds a cluster, `./lab walk cka 12`
upgrades one, `./lab walk cka 13` builds a highly available control plane, and `./lab begin cka-20`, `cka-21`,
`cka-22` and `cka-23` grade a join, an upgrade, adding control plane nodes, and installing a Pod network.

## etcd backup and restore

```bash
etcdctl --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key \
  snapshot save /backup/snap.db
etcdutl snapshot status /backup/snap.db -w table
etcdutl snapshot restore /backup/snap.db --data-dir /var/lib/etcd-restored
# then change the etcd-data hostPath in /etc/kubernetes/manifests/etcd.yaml
```

## RBAC

```bash
kubectl create role r --verb=get,list --resource=pods -n ns
kubectl create rolebinding rb --role=r --serviceaccount=ns:sa -n ns
kubectl create clusterrole cr --verb=get --resource=nodes
kubectl create clusterrolebinding crb --clusterrole=cr --user=jane
kubectl auth can-i list pods -n ns --as=system:serviceaccount:ns:sa
```

A RoleBinding to a ClusterRole grants it in that namespace only.

## Scheduling

```bash
kubectl taint node n1 dedicated=db:NoSchedule        # add a trailing - to remove
kubectl label node n1 disk=ssd
kubectl cordon n1; kubectl uncordon n1
kubectl autoscale deploy/web --min=2 --max=5 --cpu=50%
```

```yaml
spec:
  nodeSelector: { disk: ssd }
  tolerations: [{ key: dedicated, operator: Equal, value: db, effect: NoSchedule }]
  topologySpreadConstraints:
    - maxSkew: 1
      topologyKey: kubernetes.io/hostname
      whenUnsatisfiable: DoNotSchedule
      labelSelector: { matchLabels: { app: web } }
```

## Storage

```yaml
apiVersion: v1
kind: PersistentVolume
metadata: { name: pv1 }
spec:
  capacity: { storage: 1Gi }
  accessModes: [ReadWriteOnce]
  persistentVolumeReclaimPolicy: Retain
  storageClassName: manual
  hostPath: { path: /mnt/data }
---
apiVersion: v1
kind: PersistentVolumeClaim
metadata: { name: pvc1 }
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: manual
  resources: { requests: { storage: 1Gi } }
```

- Access modes: `ReadWriteOnce` (one node), `ReadOnlyMany`, `ReadWriteMany`, `ReadWriteOncePod`.
- A claim binds when class, access mode and size all fit. `WaitForFirstConsumer` waits for a Pod.
- `Retain` keeps the volume after the claim is deleted; `Delete` removes it. To reuse a `Released` volume, clear
  its `spec.claimRef`.
- To grow a claim, edit its request; the class needs `allowVolumeExpansion: true`.

## Output tricks

```bash
kubectl get pods -A --sort-by=.metadata.creationTimestamp
kubectl get nodes -o jsonpath='{range .items[*]}{.metadata.name}{"\t"}{.status.nodeInfo.kubeletVersion}{"\n"}{end}'
kubectl get pods -o custom-columns=NAME:.metadata.name,IMAGE:.spec.containers[*].image
kubectl top pods -A --sort-by=cpu
```
