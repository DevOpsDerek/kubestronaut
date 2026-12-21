# shellcheck shell=bash
helm upgrade cilium cilium --repo https://helm.cilium.io --version "$CILIUM_VERSION" -n kube-system \
  --reuse-values --set encryption.enabled=true --set encryption.type=wireguard --wait
kubectl -n kube-system rollout status ds/cilium --timeout=300s
