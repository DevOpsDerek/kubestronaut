#!/usr/bin/env bash
# Print the kind config for the local cluster.
set -euo pipefail

cat <<YAML
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
networking:
  podSubnet: 10.244.0.0/16
  serviceSubnet: 10.96.0.0/16
YAML
case "$LOCAL_CNI" in
  kindnet) ;;
  cilium) printf '  disableDefaultCNI: true\n  kubeProxyMode: none\n' ;;
  none) printf '  disableDefaultCNI: true\n' ;;
esac
cat <<YAML
nodes:
  - role: control-plane
    extraPortMappings:
      - { containerPort: 30080, hostPort: ${HTTP_PORT}, listenAddress: 127.0.0.1 }
      - { containerPort: 30443, hostPort: ${HTTPS_PORT}, listenAddress: 127.0.0.1 }
YAML
for ((i = 0; i < LOCAL_WORKERS; i++)); do echo "  - role: worker"; done
