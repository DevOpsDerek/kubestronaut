# shellcheck shell=bash
# Cluster components. Each addon_<name> is idempotent and works on both targets
# unless it says otherwise.

chart() { # release namespace chart repo version [helm args...]
  local rel=$1 ns=$2 name=$3 repo=$4 ver=$5 dir try rc=0; shift 5
  info "installing $rel ($name $ver)"
  # Download first, and try again after a network error, which would otherwise fail the whole setup.
  dir=$(mktemp -d)
  for try in 1 2 3; do
    helm pull "$name" --repo "$repo" --version "$ver" --destination "$dir" >/dev/null && break
    ((try < 3)) || { rm -rf "$dir"; die "could not download the $name chart $ver from $repo"; }
    echo "download failed; trying again in 15 seconds" >&2
    sleep 15
  done
  helm upgrade --install "$rel" "$dir"/*.tgz \
    --namespace "$ns" --create-namespace --wait --timeout 10m "$@" >/dev/null || rc=$?
  rm -rf "$dir"
  return "$rc"
}

cilium_args() {
  echo "--set ipam.mode=cluster-pool --set ipam.operator.clusterPoolIPv4PodCIDRList={10.244.0.0/16}"
  # Restart the agents and the operator when the configuration changes: the operator registers the CRDs that
  # features such as BGP need, and the agents wait for them.
  echo "--set rollOutCiliumPods=true --set operator.rollOutPods=true --set operator.replicas=1"
  echo "--set hubble.relay.enabled=true"
  if [[ $TARGET == aks ]]; then
    # AKS always runs kube-proxy, so leave Services to it.
    echo "--set aksbyocni.enabled=true --set kubeProxyReplacement=false"
  else
    echo "--set kubeProxyReplacement=true --set k8sServiceHost=$CP_NODE --set k8sServicePort=6443"
    # Istio sidecars must see the original Service address, so skip socket-level translation in pods.
    echo "--set socketLB.hostNamespaceOnly=true"
    # kind forwards DNS with iptables rules on the node. Pure eBPF routing would bypass them and break
    # lookups of external names.
    echo "--set bpf.hostLegacyRouting=true"
    # Needed by the egress gateway exercise; both require kube-proxy replacement.
    echo "--set bpf.masquerade=true --set egressGateway.enabled=true"
    # BGP, for the walkthrough and exercise with an outside router (./lab router). Idle until configured.
    echo "--set bgpControlPlane.enabled=true"
  fi
}

addon_cilium() { # extra helm args are passed through and remembered by later upgrades
  if helm status cilium -n kube-system >/dev/null 2>&1; then set -- --reset-then-reuse-values "$@"; fi
  # shellcheck disable=SC2046
  chart cilium kube-system cilium https://helm.cilium.io "$CILIUM_VERSION" $(cilium_args) "$@"
}

addon_core() {
  info "installing Gateway API CRDs ($GATEWAY_API_VERSION)"
  retry 90 kubectl apply --server-side -f \
    "https://github.com/kubernetes-sigs/gateway-api/releases/download/$GATEWAY_API_VERSION/standard-install.yaml" >/dev/null
  if [[ $TARGET == local ]]; then # AKS ships metrics-server
    local ms
    chart metrics-server kube-system metrics-server https://kubernetes-sigs.github.io/metrics-server \
      "$METRICS_SERVER_CHART" --set 'args={--kubelet-insecure-tls}' &
    ms=$!
    chart traefik traefik traefik https://traefik.github.io/charts "$TRAEFIK_CHART" -f "$ROOT/addons/traefik.yaml" \
      --set service.spec.type=NodePort --set ports.web.nodePort=30080 --set ports.websecure.nodePort=30443
    wait "$ms"
  else
    chart traefik traefik traefik https://traefik.github.io/charts "$TRAEFIK_CHART" -f "$ROOT/addons/traefik.yaml"
  fi
}

addon_cert-manager() {
  chart cert-manager cert-manager cert-manager https://charts.jetstack.io "$CERT_MANAGER_CHART" \
    --set crds.enabled=true --set config.gatewayAPI.enabled=true
}
addon_istio() { # sidecar mode; label a namespace istio-injection=enabled to use it
  local repo=https://blob.istio.io/istio-release/charts
  chart istio-base istio-system base "$repo" "$ISTIO_CHART" --set defaultRevision=default
  chart istiod istio-system istiod "$repo" "$ISTIO_CHART" --set pilot.resources.requests.memory=256Mi
}
addon_kyverno() {
  chart kyverno kyverno kyverno https://kyverno.github.io/kyverno "$KYVERNO_CHART"
}
addon_falco() {
  chart falco falco falco https://falcosecurity.github.io/charts "$FALCO_CHART" \
    --set driver.kind=modern_ebpf --set tty=true
}
addon_trivy() {
  chart trivy-operator trivy-system trivy-operator https://aquasecurity.github.io/helm-charts "$TRIVY_OPERATOR_CHART" \
    --set operator.scanJobsConcurrentLimit=1 # one scan at a time: parallel scans starve a small cluster
}
addon_monitoring() {
  chart monitoring monitoring kube-prometheus-stack https://prometheus-community.github.io/helm-charts \
    "$PROMETHEUS_STACK_CHART"
}
addon_hubble-ui() { addon_cilium --set hubble.ui.enabled=true; }
addon_multus() {
  # Cilium normally removes other CNI configs, which would disable Multus.
  if helm status cilium -n kube-system >/dev/null 2>&1; then addon_cilium --set cni.exclusive=false; fi
  info "installing multus ($MULTUS_VERSION)"
  kubectl apply -f "https://raw.githubusercontent.com/k8snetworkplumbingwg/multus-cni/$MULTUS_VERSION/deployments/multus-daemonset-thick.yml" >/dev/null
  # The upstream 50Mi limit gets the daemon OOM-killed when several pods start together.
  kubectl -n kube-system set resources ds/kube-multus-ds -c kube-multus --limits=memory=200Mi >/dev/null
  if [[ $TARGET == local ]]; then install_cni_plugins; fi
  kubectl -n kube-system rollout status ds/kube-multus-ds --timeout=5m >/dev/null
}
# kind ships only the few CNI plugins it needs. Exercises use macvlan and bridge.
install_cni_plugins() {
  local v=v1.9.0 n arch
  for n in $(kind get nodes --name "$CLUSTER"); do
    if on_node "$n" test -x /opt/cni/bin/macvlan; then continue; fi
    arch=$(on_node "$n" dpkg --print-architecture)
    curl -fsSL "https://github.com/containernetworking/plugins/releases/download/$v/cni-plugins-linux-$arch-$v.tgz" |
      on_node "$n" tar -xz -C /opt/cni/bin ./macvlan ./bridge ./static ./host-local
  done
}

# shellcheck disable=SC2034 # used by ./lab
ADDONS="cert-manager istio kyverno falco trivy monitoring hubble-ui multus"
