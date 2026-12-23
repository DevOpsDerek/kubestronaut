# shellcheck shell=bash
# An outside router for BGP practice: one FRR container on kind's Docker network, next to the lab cluster's nodes,
# as a top-of-rack router would be next to real ones. It speaks BGP as AS 65000 and accepts sessions from any
# address on that network that comes as AS 65001, so the cluster's nodes can peer with it without it being told
# their addresses. The cluster announces routes to it; it announces none back.

ROUTER=kubestronaut-router
ROUTER_LABEL=io.kubestronaut.playground=router
ROUTER_ASN=65000
ROUTER_CLUSTER_ASN=65001

router_usage() {
  cat <<TXT
outside BGP router for the local lab cluster (CKNE: routing to expose networks)
  ./lab router up       start $ROUTER (FRR, AS $ROUTER_ASN) on the cluster's Docker network
  ./lab router status   its address, BGP sessions and the routes it has learned
  ./lab router down     remove it
  ./lab router shell    a shell on it; vtysh is FRR's own CLI (show bgp summary, show ip route bgp)
TXT
}

router_exists() { docker ps -a -q --filter "label=$ROUTER_LABEL" | grep -q .; }
router_ip() { docker inspect -f '{{with index .NetworkSettings.Networks "kind"}}{{.IPAddress}}{{end}}' "$ROUTER"; }
router_vtysh() { docker exec "$ROUTER" vtysh -c "$*"; }

router_up() {
  [[ $TARGET == local ]] || die "the router runs next to the local cluster only: ./lab use local"
  require_cluster
  if router_exists; then info "$ROUTER already exists at $(router_ip)"; return; fi
  local subnet dir
  subnet=$(docker network inspect kind --format '{{range .IPAM.Config}}{{.Subnet}} {{end}}' | tr ' ' '\n' | grep -m1 '\.') ||
    die "could not find the IPv4 range of Docker network kind"
  info "starting $ROUTER (FRR, AS $ROUTER_ASN), accepting BGP from AS $ROUTER_CLUSTER_ASN in $subnet"
  dir=$(mktemp -d)
  docker run --rm --entrypoint cat "$FRR_IMAGE" /etc/frr/daemons | sed 's/^bgpd=no/bgpd=yes/' >"$dir/daemons"
  cat >"$dir/frr.conf" <<CONF
frr defaults traditional
hostname router
log stdout informational
!
router bgp $ROUTER_ASN
 ! Accept routes from the cluster without an import policy (FRR requires one for eBGP by default).
 no bgp ebgp-requires-policy
 neighbor CLUSTER peer-group
 neighbor CLUSTER remote-as $ROUTER_CLUSTER_ASN
 ! Any address in the kind network may open a session as a member of CLUSTER.
 bgp listen range $subnet peer-group CLUSTER
!
CONF
  docker create --name "$ROUTER" --hostname router --label "$ROUTER_LABEL" --network kind \
    --cap-add NET_ADMIN --cap-add NET_RAW --cap-add SYS_ADMIN "$FRR_IMAGE" >/dev/null
  docker cp -q "$dir/daemons" "$ROUTER:/etc/frr/daemons"
  docker cp -q "$dir/frr.conf" "$ROUTER:/etc/frr/frr.conf"
  rm -rf "$dir"
  docker start "$ROUTER" >/dev/null
  # Copied files keep this machine's owner; vtysh, FRR's CLI, reads them only as its own user's.
  docker exec "$ROUTER" sh -c 'echo "service integrated-vtysh-config" >/etc/frr/vtysh.conf && chown frr:frr /etc/frr/*'
  retry 60 router_vtysh 'show bgp summary' >/dev/null 2>&1 || die "FRR did not start. See: docker logs $ROUTER"
  info "ready at $(router_ip). Next: ./lab walk ckne 9"
}

router_status() {
  if ! router_exists; then echo "outside router: none (start it with ./lab router up)"; return; fi
  echo "outside router: $ROUTER at $(router_ip), AS $ROUTER_ASN"
  router_vtysh 'show bgp summary' 2>/dev/null | sed -n '/^Neighbor/,$p'
  router_vtysh 'show ip route bgp' 2>/dev/null | grep '^B' || echo "no routes learned over BGP yet"
}

router_down() {
  if router_exists; then docker rm -f "$ROUTER" >/dev/null; info "$ROUTER removed"; else info "no router to remove"; fi
}

cmd_router() {
  local sub=${1:-help}
  if (($#)); then shift; fi
  case "$sub" in
    up) router_up ;;
    status) router_status ;;
    down) router_down ;;
    shell) router_exists || die "no router: ./lab router up"; docker exec -it "$ROUTER" sh ;;
    help | -h | --help) router_usage ;;
    *) router_usage; die "unknown router command: $sub" ;;
  esac
}
