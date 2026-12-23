title: Verify platform binaries
domain: Cluster Setup
minutes: 6
targets: local
namespace: cks-21
---
# Verify platform binaries

Someone downloaded Kubernetes binaries to `/opt/candidates` on the control plane node, `kubestronaut-control-plane`,
to install them on new machines. They are meant to be the official ones for the Kubernetes release this cluster
runs, for the node's architecture. Open a shell there with `./lab node kubestronaut-control-plane`.

Delete every file in `/opt/candidates` whose SHA-512 checksum differs from the one published for that release at
`https://dl.k8s.io/release/<version>/bin/linux/<arch>/<name>.sha512`. Keep the files that match, unchanged.

- `kubelet --version` on the node shows the release.
- `uname -m` shows the architecture: `aarch64` is `arm64`, and `x86_64` is `amd64`.
