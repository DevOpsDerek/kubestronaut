# shellcheck shell=bash
# On the control plane node. The release and architecture, then each file's checksum against the published one.
# A .sha512 file holds the checksum only, so add the file name for sha512sum -c.
# shellcheck disable=SC2016 # expanded on the node
on_node "$CP_NODE" bash -c '
  set -euo pipefail
  version=$(kubelet --version | cut -d" " -f2)                      # such as v1.37.0
  arch=$(uname -m | sed "s/aarch64/arm64/; s/x86_64/amd64/")
  cd /opt/candidates
  for f in *; do
    sum=$(curl -fsSL "https://dl.k8s.io/release/$version/bin/linux/$arch/$f.sha512")
    if echo "$sum  $f" | sha512sum --check --quiet; then echo "$f: matches"; else echo "$f: differs, deleting"; rm "$f"; fi
  done'
