# shellcheck shell=bash
on_node "$WORKER_NODE" rm -rf /var/lib/kubelet/seccomp/profiles/no-mkdir.json /root/cks-10
