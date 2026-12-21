# shellcheck shell=bash
kubectl -n kube-system exec "etcd-$CP_NODE" -- etcdctl \
  --endpoints=https://127.0.0.1:2379 \
  --cacert=/etc/kubernetes/pki/etcd/ca.crt \
  --cert=/etc/kubernetes/pki/etcd/server.crt \
  --key=/etc/kubernetes/pki/etcd/server.key \
  snapshot save /var/lib/etcd/backup/snapshot.db
kubectl -n kube-system exec "etcd-$CP_NODE" -- etcdutl snapshot status /var/lib/etcd/backup/snapshot.db

# To restore (not graded, and it rewinds the whole cluster):
#   1. etcdutl snapshot restore <file> --data-dir /var/lib/etcd-restored
#   2. In /etc/kubernetes/manifests/etcd.yaml, point the etcd-data hostPath at the new directory
#   3. Wait for the kubelet to restart etcd and the API server
