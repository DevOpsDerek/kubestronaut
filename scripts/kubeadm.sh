# shellcheck shell=bash
# kubeadm practice nodes: bare containers made from the pinned kind node images, on their own Docker network,
# separate from the lab cluster. kind normally runs kubeadm for you; on these nodes you run it yourself.
# 'nodes' and 'cluster' make a control plane node and a worker. 'ha' makes three control plane nodes and a load
# balancer in front of their API servers, for a highly available control plane (walkthrough cka 13).
#
# They differ from a real node in three ways, all set up here; walkthrough cka 11 explains the first two:
# - Docker Desktop's VM has swap, which the kubelet refuses by default: /etc/default/kubelet allows it.
#   (A real node runs swapoff -a instead. In a container that would switch swap off for the whole VM.)
# - kube-proxy cannot set the host-wide conntrack table size from inside a container. 'cluster' handles this in
#   its kubeadm config; after a plain 'kubeadm init' you set conntrack.maxPerCore to 0 in kube-proxy's ConfigMap.
# - kubeadm's preflight reads the kernel's build options. Docker Desktop's kernel publishes them in
#   /proc/config.gz; a Linux host keeps them in /boot, which a container cannot see, so they are copied in.

KADM_CP=kubeadm-cp
KADM_WORKER=kubeadm-worker
KADM_LABEL=io.kubestronaut.playground=kubeadm
KADM_NET=kubestronaut-kubeadm
KADM_POD_CIDR=10.244.0.0/16
KADM_CNI=yes # no: kadm_init leaves the cluster without a Pod network, for exercise cka-23 to install one
KADM_NODES=("$KADM_CP" "$KADM_WORKER")
KADM_CP2=kubeadm-cp2
KADM_CP3=kubeadm-cp3
KADM_HA_NODES=("$KADM_CP" "$KADM_CP2" "$KADM_CP3")
KADM_LB=kubeadm-lb
KADM_ENDPOINT=$KADM_LB:6443

kadm_usage() {
  cat <<TXT
kubeadm practice (local Docker only; separate from the lab cluster, which keeps running)
  ./lab kubeadm nodes [minor]     two bare nodes, $KADM_CP and $KADM_WORKER: run kubeadm init and join yourself
  ./lab kubeadm cluster [minor]   the same nodes, already built with kubeadm (default $(kadm_prev_minor), to upgrade)
  ./lab kubeadm ha [minor]        three bare control plane nodes, $KADM_CP, $KADM_CP2 and $KADM_CP3, behind a load
                                  balancer, $KADM_ENDPOINT: build a highly available control plane yourself
  ./lab kubeadm status            show the nodes, their cluster, and what the load balancer sees
  ./lab kubeadm down              delete them
  Open a shell on one with: ./lab node $KADM_CP     Walkthroughs: ./lab walk cka 11, 12 and 13
TXT
}

kadm_prev_minor() { echo "${K8S_MINOR%.*}.$((${K8S_MINOR#*.} - 1))"; }

kadm_image() { # minor
  local var="KIND_IMAGE_${1/./_}"
  [[ -n "${!var:-}" ]] || die "no kind image pinned for Kubernetes $1. Pinned: $(compgen -v KIND_IMAGE_ | sed 's/KIND_IMAGE_//; s/_/./' | tr '\n' ' ')"
  echo "${!var}"
}

kadm_exists() { [[ -n $(docker ps -aq --filter "label=$KADM_LABEL") ]]; }

# kubectl as the cluster admin, on the control plane node.
kadm_kubectl() { docker exec -i "$KADM_CP" kubectl --kubeconfig /etc/kubernetes/admin.conf "$@"; }

kadm_booted() { [[ $(docker exec "$1" systemctl is-system-running 2>/dev/null) =~ ^(running|degraded)$ ]]; }

kadm_node() { # name image minor
  local name=$1 image=$2 minor=$3
  docker run -d --name "$name" --hostname "$name" --label "$KADM_LABEL" \
    --privileged --security-opt seccomp=unconfined --security-opt apparmor=unconfined \
    --tmpfs /tmp --tmpfs /run --volume /var --volume /lib/modules:/lib/modules:ro \
    --net "$KADM_NET" --restart=on-failure:1 --init=false --cgroupns=private --tty "$image" >/dev/null
  retry 90 kadm_booted "$name" || die "$name did not boot. See: docker logs $name"
  retry 60 docker exec "$name" crictl info >/dev/null 2>&1 || die "containerd did not start on $name"
  local release; release=$(docker exec "$name" uname -r)
  if [[ -r /boot/config-$release ]] && ! docker exec "$name" test -e /proc/config.gz; then
    docker exec "$name" mkdir -p /boot && docker cp -q "/boot/config-$release" "$name:/boot/"
  fi
  # The script goes onto the node first: run from stdin, a prompt from dpkg would read the rest of it as answers.
  docker exec -i "$name" sh -c 'cat >/tmp/prepare-node.sh' <<'NODE'
set -uo pipefail
minor=$1 cidr=$2
# A CNI the node can install offline: kind's own, kindnet, whose image is already on the node.
sed "s|{{ .PodSubnet }}|$cidr|" /kind/manifests/default-cni.yaml >/root/cni.yaml
# kind's image sets a kubelet flag in /etc/default/kubelet, a file the kubelet package also installs. Keep the
# flag, and let the package install its own copy rather than ask which one to keep.
kind_flags=$(sed -n 's/^KUBELET_EXTRA_ARGS=//p' /etc/default/kubelet 2>/dev/null)
rm -f /etc/default/kubelet
# The package repository a real node would have, for its minor version, as in the Kubernetes docs, and the
# node's own version installed from it and held. Then apt upgrades it the way the docs and the exam do.
# The node image has no gpg, so the key stays in its text (.asc) form, which apt reads as it is.
installed=no
if mkdir -p -m 755 /etc/apt/keyrings &&
  curl -fsSL --max-time 30 "https://pkgs.k8s.io/core:/stable:/v$minor/deb/Release.key" -o /etc/apt/keyrings/kubernetes-apt-keyring.asc &&
  echo "deb [signed-by=/etc/apt/keyrings/kubernetes-apt-keyring.asc] https://pkgs.k8s.io/core:/stable:/v$minor/deb/ /" >/etc/apt/sources.list.d/kubernetes.list &&
  apt-get update -q >/dev/null 2>&1; then
  v=$(kubeadm version -o short)
  pkg=$(apt-cache madison kubeadm | awk -v v="${v#v}-" 'index($3, v) == 1 {print $3; exit}')
  if [[ -n $pkg ]] && DEBIAN_FRONTEND=noninteractive apt-get install -y -q kubeadm="$pkg" kubelet="$pkg" kubectl="$pkg" >/dev/null 2>&1; then
    apt-mark hold kubeadm kubelet kubectl >/dev/null && installed=yes
  fi
fi
# Written after the packages, so that dpkg sees a file you changed: an upgrade then keeps it without asking.
echo "KUBELET_EXTRA_ARGS=${kind_flags:+$kind_flags }--fail-swap-on=false" >/etc/default/kubelet
rm -f /tmp/prepare-node.sh
echo "$installed"
NODE
  local packages
  packages=$(docker exec "$name" bash /tmp/prepare-node.sh "$minor" "$KADM_POD_CIDR" </dev/null)
  if [[ $packages != yes ]]; then
    info "note: could not install packages from pkgs.k8s.io on $name, so apt cannot upgrade it. The rest works offline"
  fi
}

kadm_nodes() { # minor [node...]: by default a control plane node and a worker
  local minor=${1:-$K8S_MINOR} image n
  if (($#)); then shift; fi
  local nodes=("$@")
  ((${#nodes[@]})) || nodes=("${KADM_NODES[@]}")
  need docker
  docker info >/dev/null 2>&1 || die "Docker is not running"
  image=$(kadm_image "$minor")
  if kadm_exists; then die "kubeadm practice nodes exist already. Delete them first: ./lab kubeadm down"; fi
  docker network inspect "$KADM_NET" >/dev/null 2>&1 || docker network create "$KADM_NET" >/dev/null
  info "creating ${nodes[*]} (Kubernetes $minor)"
  for n in "${nodes[@]}"; do kadm_node "$n" "$image" "$minor"; done
}

# The control plane endpoint: a TCP load balancer in front of the API servers on the three control plane nodes. It
# sends each connection to an API server that answers /readyz, so clients and nodes keep working while one is down.
kadm_lb() {
  local dir
  dir=$(mktemp -d)
  cat >"$dir/haproxy.cfg" <<CFG
# The control plane endpoint, $KADM_ENDPOINT, in front of the API servers on the three kubeadm practice nodes.
global
  log stdout format raw local0 info

# Docker's DNS, so a node that comes back with a new address is found again.
resolvers docker
  nameserver docker 127.0.0.11:53
  hold valid 2s

defaults
  log global
  timeout connect 3s
  timeout check 2s
  timeout client 1h
  timeout server 1h

# TCP only: TLS passes straight through, so clients check the API server's own certificate.
frontend kube-apiserver
  bind :6443
  mode tcp
  option tcplog
  default_backend control-plane

# Connections go only to API servers that answer /readyz with 200. Two failed checks, two seconds apart, take one out;
# that includes an API server whose etcd member has lost quorum.
backend control-plane
  mode tcp
  balance roundrobin
  option httpchk
  http-check connect ssl
  http-check send meth GET uri /readyz
  http-check expect status 200
  default-server check verify none inter 2s fall 2 rise 2 resolvers docker init-addr last,libc,none
$(for n in "${KADM_HA_NODES[@]}"; do echo "  server $n $n:6443"; done)

# What the load balancer thinks of each API server: ./lab kubeadm status
frontend stats
  mode http
  bind :8404
  stats enable
  stats uri /stats
  stats refresh 5s
CFG
  chmod 644 "$dir/haproxy.cfg" # HAProxy runs as its own user, not root
  info "creating $KADM_LB, the load balancer at $KADM_ENDPOINT"
  docker create --name "$KADM_LB" --hostname "$KADM_LB" --label "$KADM_LABEL" --net "$KADM_NET" \
    --restart=on-failure:3 "$HAPROXY_IMAGE" >/dev/null
  docker cp -q "$dir/haproxy.cfg" "$KADM_LB:/usr/local/etc/haproxy/haproxy.cfg"
  rm -rf "$dir"
  docker start "$KADM_LB" >/dev/null
  retry 30 kadm_lb_servers >/dev/null || { docker logs "$KADM_LB" 2>&1 | tail -5; die "the load balancer did not start"; }
}

kadm_lb_servers() { # each API server behind the load balancer, and whether it gets connections: UP or DOWN
  docker exec "$KADM_LB" wget -qO- 'http://127.0.0.1:8404/stats;csv' 2>/dev/null |
    awk -F, '$1 == "control-plane" && $2 != "BACKEND" {print $2, $18}' | grep .
}

kadm_ha() { # minor
  kadm_nodes "${1:-$K8S_MINOR}" "${KADM_HA_NODES[@]}"
  kadm_lb
}

kadm_init() { # [endpoint]: build the cluster with kubeadm, as walkthrough cka 11 does by hand (13 with an endpoint)
  local version endpoint=${1:-}
  version=$(docker exec "$KADM_CP" kubeadm version -o short)
  docker exec -i "$KADM_CP" sh -c 'cat >/root/kubeadm-config.yaml' <<YAML
apiVersion: kubeadm.k8s.io/v1beta4
kind: ClusterConfiguration
kubernetesVersion: $version${endpoint:+
controlPlaneEndpoint: $endpoint}
networking:
  podSubnet: $KADM_POD_CIDR
---
# Inside a container, kube-proxy may not change the host-wide conntrack table size: 0 leaves it alone.
apiVersion: kubeproxy.config.k8s.io/v1alpha1
kind: KubeProxyConfiguration
conntrack:
  maxPerCore: 0
YAML
  info "kubeadm init on $KADM_CP"
  docker exec "$KADM_CP" kubeadm init --config /root/kubeadm-config.yaml >"$STATE/kubeadm-init.log" 2>&1 ||
    { tail -20 "$STATE/kubeadm-init.log"; die "kubeadm init failed; full output in $STATE/kubeadm-init.log"; }
  docker exec "$KADM_CP" sh -c 'mkdir -p /root/.kube && cp /etc/kubernetes/admin.conf /root/.kube/config'
  if [[ $KADM_CNI == yes ]]; then
    kadm_kubectl apply -f /root/cni.yaml >/dev/null
    kadm_kubectl wait --for=condition=Ready "node/$KADM_CP" --timeout=180s >/dev/null
  fi
}

kadm_join() {
  info "kubeadm join on $KADM_WORKER"
  docker exec "$KADM_WORKER" sh -c "$(docker exec "$KADM_CP" kubeadm token create --print-join-command)" \
    >"$STATE/kubeadm-join.log" 2>&1 || { tail -20 "$STATE/kubeadm-join.log"; die "kubeadm join failed"; }
  if [[ $KADM_CNI == yes ]]; then
    kadm_kubectl wait --for=condition=Ready "node/$KADM_WORKER" --timeout=180s >/dev/null
    kadm_kubectl -n kube-system rollout status deployment/coredns --timeout=180s >/dev/null
  else # without a Pod network the node registers, but neither it nor CoreDNS can become ready
    retry 60 kadm_kubectl get node "$KADM_WORKER" >/dev/null 2>&1
  fi
}

kadm_status() {
  if ! kadm_exists; then echo "kubeadm practice nodes: none (create them with ./lab kubeadm nodes, or ./lab kubeadm ha)"; return; fi
  docker ps -a --filter "label=$KADM_LABEL" --format '{{.Names}}: {{.Status}} ({{.Image}})' | sed 's/@sha256:[0-9a-f]*//' | LC_ALL=C sort -t: -k1,1
  if docker inspect "$KADM_LB" >/dev/null 2>&1; then
    echo "load balancer $KADM_ENDPOINT, and whether each API server gets connections:"
    kadm_lb_servers | sed 's/^/  /' || echo "  (the load balancer is not answering)"
  fi
  # Ask the first control plane node that is running (not stopped or paused) and has a cluster.
  local n
  for n in "${KADM_HA_NODES[@]}"; do
    [[ $(docker inspect -f '{{.State.Status}}' "$n" 2>/dev/null) == running ]] || continue
    docker exec "$n" test -f /etc/kubernetes/admin.conf || continue
    docker exec "$n" kubectl --kubeconfig /etc/kubernetes/admin.conf --request-timeout=10s get nodes 2>/dev/null ||
      echo "no API server is answering"
    return
  done
  echo "no cluster yet: run kubeadm init on $KADM_CP (./lab node $KADM_CP)"
}

kadm_down() {
  local ids
  ids=$(docker ps -aq --filter "label=$KADM_LABEL")
  if [[ -n $ids ]]; then
    # shellcheck disable=SC2086 # one ID per word
    docker rm -f -v $ids >/dev/null
  fi
  docker network rm "$KADM_NET" >/dev/null 2>&1 || true
  info "kubeadm practice nodes deleted"
}

cmd_kubeadm() {
  local sub=${1:-help}
  if (($#)); then shift; fi
  case "$sub" in
    nodes) kadm_nodes "$@"; info "ready. Next: ./lab walk cka 11, or ./lab node $KADM_CP and kubeadm init" ;;
    cluster)
      local minor=${1:-$(kadm_prev_minor)}
      kadm_nodes "$minor"
      kadm_init
      kadm_join
      kadm_kubectl get nodes
      info "ready. Next: ./lab walk cka 12 to upgrade it, or ./lab node $KADM_CP"
      ;;
    ha)
      kadm_ha "$@"
      kadm_status
      info "ready. Next: ./lab walk cka 13, or ./lab node $KADM_CP and kubeadm init --control-plane-endpoint $KADM_ENDPOINT"
      ;;
    status) kadm_status ;;
    down) kadm_down ;;
    help | -h | --help) kadm_usage ;;
    *) kadm_usage; die "unknown kubeadm command '$sub'" ;;
  esac
}
