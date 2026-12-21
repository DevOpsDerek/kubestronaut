# shellcheck shell=bash
all_on() {
  local p
  for p in $(kubectl -n kube-system get pods -l k8s-app=cilium -o name); do
    grep -qi 'Encryption: *Wireguard' <<<"$(kubectl -n kube-system exec "$p" -c cilium-agent -- cilium-dbg encrypt status)" || return 1
  done
}
ok "every agent encrypts with WireGuard" all_on
eq "Cilium version is unchanged" "$CILIUM_VERSION" sh -c "helm list -n kube-system -o json | jq -r '.[]|select(.name==\"cilium\").app_version'"
ok "Hubble setting is unchanged" kubectl -n kube-system get deploy hubble-relay
finish
