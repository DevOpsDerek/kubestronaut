# shellcheck shell=bash
new_ns cks-21
# Copies of the node's own binaries, which are the official release builds, and of the running API server's and
# scheduler's. Two of them are then changed, as a tampered download would be.
# shellcheck disable=SC2016 # expanded on the node
on_node "$CP_NODE" bash -c '
  set -e
  rm -rf /opt/candidates && mkdir -p /opt/candidates
  cp /usr/bin/kubelet /usr/bin/kubectl /usr/bin/kubeadm /opt/candidates/
  for c in kube-apiserver kube-scheduler; do cp "/proc/$(pgrep -x "$c" | head -n 1)/root/usr/local/bin/$c" /opt/candidates/; done
  printf "\n" >>/opt/candidates/kubectl
  printf "\0\0\0\0" >>/opt/candidates/kube-scheduler'
