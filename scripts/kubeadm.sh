# shellcheck shell=bash
# kubeadm practice nodes: two bare containers made from the pinned kind node images, on their own Docker network,
# separate from the lab cluster. kind normally runs kubeadm for you; on these nodes you run it yourself.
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
KADM_NODES=("$KADM_CP" "$KADM_WORKER")

kadm_usage() {
  cat <<TXT
kubeadm practice (local Docker only; separate from the lab cluster, which keeps running)
  ./lab kubeadm nodes [minor]     two bare nodes, $KADM_CP and $KADM_WORKER: run kubeadm init and join yourself
  ./lab kubeadm cluster [minor]   the same nodes, already built with kubeadm (default $(kadm_prev_minor), to upgrade)
  ./lab kubeadm status            show the nodes and their cluster
  ./lab kubeadm down              delete them
  Open a shell on one with: ./lab node $KADM_CP     Walkthroughs: ./lab walk cka 11, ./lab walk cka 12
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

kadm_nodes() { # minor
  local minor=${1:-$K8S_MINOR} image
  need docker
  docker info >/dev/null 2>&1 || die "Docker is not running"
  image=$(kadm_image "$minor")
  if kadm_exists; then die "kubeadm practice nodes exist already. Delete them first: ./lab kubeadm down"; fi
  docker network inspect "$KADM_NET" >/dev/null 2>&1 || docker network create "$KADM_NET" >/dev/null
  info "creating $KADM_CP and $KADM_WORKER (Kubernetes $minor)"
  for n in "${KADM_NODES[@]}"; do kadm_node "$n" "$image" "$minor"; done
}

kadm_init() { # Build the cluster with kubeadm, as walkthrough cka 11 does by hand.
  local version
  version=$(docker exec "$KADM_CP" kubeadm version -o short)
  docker exec -i "$KADM_CP" sh -c 'cat >/root/kubeadm-config.yaml' <<YAML
apiVersion: kubeadm.k8s.io/v1beta4
kind: ClusterConfiguration
kubernetesVersion: $version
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
  kadm_kubectl apply -f /root/cni.yaml >/dev/null
  kadm_kubectl wait --for=condition=Ready "node/$KADM_CP" --timeout=180s >/dev/null
}

kadm_join() {
  info "kubeadm join on $KADM_WORKER"
  docker exec "$KADM_WORKER" sh -c "$(docker exec "$KADM_CP" kubeadm token create --print-join-command)" \
    >"$STATE/kubeadm-join.log" 2>&1 || { tail -20 "$STATE/kubeadm-join.log"; die "kubeadm join failed"; }
  kadm_kubectl wait --for=condition=Ready "node/$KADM_WORKER" --timeout=180s >/dev/null
  kadm_kubectl -n kube-system rollout status deployment/coredns --timeout=180s >/dev/null
}

kadm_status() {
  if ! kadm_exists; then echo "kubeadm practice nodes: none (create them with ./lab kubeadm nodes)"; return; fi
  docker ps -a --filter "label=$KADM_LABEL" --format '{{.Names}}: {{.Status}} ({{.Image}})' | sed 's/@sha256:[0-9a-f]*//'
  if docker exec "$KADM_CP" test -f /etc/kubernetes/admin.conf 2>/dev/null; then
    kadm_kubectl get nodes 2>/dev/null || echo "the API server on $KADM_CP is not answering"
  else
    echo "no cluster yet: run kubeadm init on $KADM_CP (./lab node $KADM_CP)"
  fi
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
    status) kadm_status ;;
    down) kadm_down ;;
    help | -h | --help) kadm_usage ;;
    *) kadm_usage; die "unknown kubeadm command '$sub'" ;;
  esac
}
