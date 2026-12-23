# shellcheck shell=bash
eq "Flannel is ready on both nodes" "2/2" \
  kadm_kubectl -n kube-flannel get daemonset kube-flannel-ds -o jsonpath='{.status.numberReady}/{.status.desiredNumberScheduled}'
ready() { kadm_kubectl get nodes -o jsonpath='{range .items[*]}{.status.conditions[?(@.type=="Ready")].status}{"\n"}{end}' | sort -u; }
eq "both nodes are Ready" True ready
# A node is Ready as soon as a network plugin's configuration file exists, even when the plugin cannot work, so look
# at what the network does: CoreDNS's addresses, and whether each node can reach them.
dns_ips() { kadm_kubectl -n kube-system get pods -l k8s-app=kube-dns --field-selector=status.phase=Running -o jsonpath='{.items[*].status.podIP}'; }
in_cidr() { local ips; ips=$(dns_ips); [[ -n $ips ]] && ! tr ' ' '\n' <<<"$ips" | grep -qv '^10\.32\.'; }
ok "CoreDNS runs, with addresses from the cluster's Pod CIDR" in_cidr
reach() {
  local ip n ips
  ips=$(dns_ips)
  [[ -n $ips ]] || return 1
  for ip in $ips; do
    for n in "$KADM_CP" "$KADM_WORKER"; do
      [[ $(docker exec "$n" curl -s --max-time 5 "http://$ip:8181/ready") == OK ]] || return 1
    done
  done
}
ok "both nodes reach CoreDNS at its Pod addresses" retry 30 reach
finish
