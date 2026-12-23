# shellcheck shell=bash
lb() { kubectl -n ckne-22 get service "$1" -o jsonpath='{.status.loadBalancer.ingress[0].ip}'; }
routes() { router_vtysh 'show ip route bgp' 2>/dev/null; }
sessions() { router_vtysh 'show bgp summary json' 2>/dev/null | grep -Eo '"state": ?"Established"' | wc -l | tr -d ' '; }
pod_ranges() {
  local r cidr
  r=$(routes)
  for cidr in $(kubectl get ciliumnodes -o jsonpath='{.items[*].spec.ipam.podCIDRs[*]}'); do
    grep -q " $cidr " <<<"$r" || return 1
  done
}
in_range() { [[ $(lb shop) =~ ^10\.99\.1\.([0-9]+)$ ]] && ((BASH_REMATCH[1] >= 10 && BASH_REMATCH[1] <= 20)); }
announced() { local ip; ip=$(lb shop); [[ -n $ip ]] && grep -q " $ip/32 " <<<"$(routes)"; }
reached() { local ip; ip=$(lb shop); [[ -n $ip ]] && docker exec "$ROUTER" wget -qO- -T 5 "http://$ip/hostname" | grep -q '^shop-'; }

eq "the router has a BGP session with every node" "$(kubectl get nodes --no-headers | wc -l | tr -d ' ')" sessions
ok "the router has a route to every node's Pod range" pod_ranges
ok "shop has an external address from 10.99.1.10 to 10.99.1.20" in_range
eq "other has no external address" "" lb other
ok "the router learned a route to shop's address" announced
ok "the router reaches shop at that address" reached
finish
