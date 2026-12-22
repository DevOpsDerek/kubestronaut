# etcdctl and etcdutl: back up and inspect etcd

etcd stores the whole cluster state. `etcdctl` talks to a running etcd over the network; `etcdutl` works on etcd
files directly, with no server needed. Backups and restores are a classic CKA task; reading raw keys proves
encryption at rest in the CKS. Lab exercise: `cka-05`.

## Connecting

On kubeadm clusters etcd requires TLS client certificates. Copy the paths from the etcd manifest
(`/etc/kubernetes/manifests/etcd.yaml`) or `kubectl -n kube-system describe pod etcd-NODE`:

```bash
export ETCDCTL_API=3   # the default in etcd 3.4 and later; harmless to set
etcdctl --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key \
  endpoint health
```

To avoid repeating the flags, export them: `ETCDCTL_ENDPOINTS`, `ETCDCTL_CACERT`, `ETCDCTL_CERT`, `ETCDCTL_KEY`.

## Commands

| Command | What it does |
|---|---|
| `etcdctl endpoint health` | Is etcd answering? |
| `etcdctl endpoint status -w table` | Version, database size, leader, raft term per endpoint. |
| `etcdctl member list -w table` | The members of the etcd cluster and their URLs. |
| `etcdctl snapshot save /opt/backup.db` | Takes a consistent backup from the running server. **This is the backup command.** |
| `etcdutl snapshot status /opt/backup.db -w table` | Checks a snapshot file: hash, revision, keys, size. (`etcdctl snapshot status` is deprecated.) |
| `etcdutl snapshot restore /opt/backup.db --data-dir /var/lib/etcd-restore` | Restores a snapshot into a **new** data folder. (`etcdctl snapshot restore` is deprecated and removed in etcd 3.6.) |
| `etcdctl get /registry/pods/default/web` | Reads a raw key. Values are binary protobuf, so pipe through `hexdump -C` to look at them. |
| `etcdctl get /registry/secrets/NS/NAME \| hexdump -C` | Shows how a Secret is stored. A `k8s:enc:aescbc:v1:` (or `aesgcm`, `kms`) prefix means it is encrypted at rest; readable values mean it is not. |
| `etcdctl get /registry --prefix --keys-only \| head` | Lists keys. Every object lives under `/registry/<resource>/<namespace>/<name>`. |
| `etcdctl defrag` | Reclaims space after many deletes. Not an exam task, but useful on real clusters. |

## Restore on a kubeadm cluster

1. Restore into a new folder: `etcdutl snapshot restore /opt/backup.db --data-dir /var/lib/etcd-restore`.
2. Point etcd at it: edit `/etc/kubernetes/manifests/etcd.yaml` and change the `hostPath` of the `etcd-data`
   volume to `/var/lib/etcd-restore` (if you changed `--data-dir` too, keep the two consistent).
3. Wait: the kubelet restarts etcd, and then the API server reconnects. `crictl ps` on the node, then
   `kubectl get pods -A`, confirm it. This can take a minute or two.

Do not restore over the live data folder, and keep a copy of the manifest **outside**
`/etc/kubernetes/manifests` before editing it.

## Where to find things

| Item | Usual location on kubeadm |
|---|---|
| etcd manifest | `/etc/kubernetes/manifests/etcd.yaml` |
| Data | `/var/lib/etcd` |
| Certificates | `/etc/kubernetes/pki/etcd/` (`ca.crt`, `server.crt`, `server.key`, `peer.*`, `healthcheck-client.*`) |
| API server's etcd client certificate | `/etc/kubernetes/pki/apiserver-etcd-client.crt` and `.key` |
| Client port / peer port | 2379 / 2380 |

If `etcdctl` is not installed on the node, run it inside the etcd Pod:
`kubectl -n kube-system exec etcd-NODE -- etcdctl --endpoints=... --cacert=... --cert=... --key=... endpoint health`
(the certificate paths are the same, because the Pod mounts them).
