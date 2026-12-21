# shellcheck shell=bash
ok "snapshot exists" on_node "$CP_NODE" test -s /var/lib/etcd/backup/snapshot.db
ok "snapshot is valid" kubectl -n kube-system exec "etcd-$CP_NODE" -- etcdutl snapshot status /var/lib/etcd/backup/snapshot.db
finish
