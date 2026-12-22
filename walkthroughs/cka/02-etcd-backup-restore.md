# 2. Back up and restore etcd

Exam domain: Cluster Architecture, Installation and Configuration (etcd backup and restore).

**Local cluster only. The restore rewinds the whole cluster** to the moment of the backup, a few minutes earlier, so
do this when no lab is set up. On AKS, Microsoft runs etcd and you cannot reach it.

etcd holds every object in the cluster. A backup is a snapshot of its database, taken through its client port with a
client certificate. etcd's own Pod spec tells you the endpoint and the certificate files:

```bash
kubectl create namespace walk
kubectl -n walk create configmap before-backup --from-literal=made=before
kubectl -n kube-system get pod etcd-kubestronaut-control-plane -o yaml |
  grep -E -- '--(listen-client-urls|cert-file|key-file|trusted-ca-file|data-dir)='
```

Each flag maps onto an `etcdctl` option: `--trusted-ca-file` becomes `--cacert`, `--cert-file` becomes `--cert` and
`--key-file` becomes `--key`. In the exam, read them from `/etc/kubernetes/manifests/etcd.yaml` on the control plane
node.

Take the snapshot on the control plane node. The exam's node has `etcdctl` and `etcdutl` installed. The lab's node
does not, so the first line copies them out of the running etcd container:

```bash
# on the node: ./lab node kubestronaut-control-plane
cp /proc/$(pgrep -x etcd)/root/usr/local/bin/etcdctl /proc/$(pgrep -x etcd)/root/usr/local/bin/etcdutl /usr/local/bin/
etcdctl --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key \
  snapshot save /root/walk-snapshot.db
etcdutl snapshot status /root/walk-snapshot.db -w table
```

Change something after the backup, so that you can see the restore work:

```bash
kubectl -n walk create configmap after-backup --from-literal=made=after
kubectl -n walk get configmaps
```

Restore. etcd must not run while its data directory is replaced, and the API server should not run either, or it
keeps serving what it had cached. Both are static Pods, so you stop them by moving their manifests out of the
manifests folder (never into another folder the kubelet reads, and never as a second file inside it):

```bash
# on the node: ./lab node kubestronaut-control-plane
mv /etc/kubernetes/manifests/etcd.yaml /etc/kubernetes/manifests/kube-apiserver.yaml /root/
while crictl ps -q --name 'etcd|kube-apiserver' | grep -q .; do sleep 2; done     # wait until both have stopped
mv /var/lib/etcd /var/lib/etcd.before-restore                                     # keep the old data, just in case
etcdutl snapshot restore /root/walk-snapshot.db --data-dir /var/lib/etcd \
  --bump-revision 1000000000 --mark-compacted
mv /root/etcd.yaml /root/kube-apiserver.yaml /etc/kubernetes/manifests/
```

`etcdutl snapshot restore` writes a new data directory from the snapshot. The two extra flags move etcd's revision
counter well past anything a client has seen, so that every controller and kubelet reads the state again instead of
trusting its cache. They are optional in the exam, but harmless.

The kubelet starts etcd and the API server again within a minute or so. From your own terminal:

```bash
sleep 20
until kubectl get --raw /readyz >/dev/null 2>&1; do sleep 5; done
kubectl -n walk get configmaps        # before-backup is back; after-backup never happened
kubectl get nodes
```

**The other common method** leaves the old directory where it is: restore into a new directory, such as
`--data-dir /var/lib/etcd-restored`, then edit `etcd.yaml` and change the `hostPath` of the `etcd-data` volume to
that directory. The kubelet sees the change and restarts etcd on the restored data. Either way, the data directory
that etcd's `hostPath` points at is the one it uses. If etcd does not start, `crictl ps -a --name etcd` and
`crictl logs <id>` say why.

Remove the old data and the snapshot:

```bash
# on the node: ./lab node kubestronaut-control-plane
rm -rf /var/lib/etcd.before-restore /root/walk-snapshot.db
```

Check yourself:

1. Which three files does `etcdctl snapshot save` need, and where in the etcd manifest do you find them?
2. Why stop the API server while you restore?
3. You restored into `/var/lib/etcd-restored` and changed nothing else. Is the cluster using the backup?
4. You put a backup copy of `etcd.yaml` in `/etc/kubernetes/manifests/`. What happens?

Then practise: `./lab begin cka-05` (back up etcd).

Clean up: `kubectl delete namespace walk`
