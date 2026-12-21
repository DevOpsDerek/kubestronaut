# shellcheck shell=bash
if [[ $(helm get values cilium -n kube-system -o json | jq -r '.encryption.enabled // false') == true ]]; then
  addon_cilium --set encryption.enabled=false
  kubectl -n kube-system rollout status ds/cilium --timeout=300s
fi
