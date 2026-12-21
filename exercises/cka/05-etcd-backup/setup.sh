# shellcheck shell=bash
new_ns cka-05
on_node "$CP_NODE" mkdir -p /var/lib/etcd/backup
