# shellcheck shell=bash
# ./lab doctor: checks this machine for what the lab needs, and says how to fix what is missing. It changes nothing.
# The minimum versions are the ones in the README's Prerequisites.

DOC_KIND_MIN=0.33
DOC_TERRAFORM_MIN=1.5

doc_ok() { printf '  ok       %s\n' "$*"; }
doc_warn() { printf '  warning  %s\n' "$*"; }
doc_bad() { printf '  missing  %s\n' "$*"; DOC_BAD=1; }

doc_version() { grep -oE '[0-9]+\.[0-9]+(\.[0-9]+)?' | head -n 1; } # the first x.y or x.y.z on stdin

doc_at_least() { # have want: true if version have is want or newer
  local IFS=. i have want
  read -ra have <<<"$1"
  read -ra want <<<"$2"
  for i in 0 1 2; do
    if ((${have[i]:-0} != ${want[i]:-0})); then ((${have[i]:-0} > ${want[i]:-0})); return; fi
  done
}

doc_tool() { # tool, what it is needed for, how to install it
  if command -v "$1" >/dev/null; then return 0; fi
  if [[ $2 == aks && $TARGET != aks ]]; then doc_warn "$1 is not installed. Only AKS needs it: $3"; else doc_bad "$1 is not installed: $3"; fi
  return 1
}

doc_docker() {
  doc_tool docker local "install Docker Desktop (https://docs.docker.com/desktop/), or Docker Engine on Linux" || return 0
  if ! docker info >/dev/null 2>&1; then doc_bad "Docker is installed but not running: start it"; return 0; fi
  local mem cpus version gib
  read -r mem cpus version <<<"$(docker info --format '{{.MemTotal}} {{.NCPU}} {{.ServerVersion}}')"
  gib=$(awk -v b="$mem" 'BEGIN { printf "%.1f", b / 1073741824 }')
  # Docker Desktop's 8 GB setting leaves about 7.7 GiB for containers.
  if ((mem < 7 * 1073741824)); then
    doc_warn "Docker $version has $gib GiB of memory. Give it 8 GB or more (Docker Desktop: Settings, Resources), or expect timeouts"
  else
    doc_ok "Docker $version is running, with $gib GiB of memory and $cpus CPUs"
  fi
}

doc_local_tools() {
  local v minor lab_minor=${K8S_MINOR#*.} others
  if doc_tool kind local "brew install kind (or see https://kind.sigs.k8s.io/docs/user/quick-start/)"; then
    v=$(kind version | doc_version)
    if doc_at_least "$v" "$DOC_KIND_MIN"; then doc_ok "kind $v"; else doc_bad "kind $v is too old for the pinned node images: install $DOC_KIND_MIN or newer"; fi
    others=$(kind get clusters 2>/dev/null | grep -vx "$CLUSTER" | paste -sd' ' -) || true
    if [[ -n $others ]]; then doc_warn "other kind clusters share Docker's memory: $others. Stop or delete them if the lab is slow"; fi
  fi
  if doc_tool kubectl both "brew install kubectl (or see https://kubernetes.io/docs/tasks/tools/)"; then
    v=$(kubectl version --client 2>/dev/null | doc_version)
    minor=$(cut -d. -f2 <<<"$v")
    if ((minor < lab_minor - 1 || minor > lab_minor + 1)); then
      doc_warn "kubectl $v is more than one minor version away from the lab's Kubernetes $K8S_MINOR, which kubectl does not support"
    else
      doc_ok "kubectl $v (the lab runs Kubernetes $K8S_MINOR)"
    fi
  fi
  if doc_tool helm both "brew install helm (or see https://helm.sh/docs/intro/install/)"; then doc_ok "helm $(helm version --short 2>/dev/null | doc_version)"; fi
  if doc_tool jq both "brew install jq"; then doc_ok "jq $(jq --version | doc_version)"; fi
  for v in curl openssl; do
    if doc_tool "$v" both "install it with your package manager"; then doc_ok "$v"; fi
  done
}

doc_ports() {
  if docker inspect "$CP_NODE" >/dev/null 2>&1; then doc_ok "ports $HTTP_PORT and $HTTPS_PORT belong to the lab cluster"; return; fi
  local port busy=()
  for port in "$HTTP_PORT" "$HTTPS_PORT"; do
    if (exec 3<>"/dev/tcp/127.0.0.1/$port") 2>/dev/null; then busy+=("$port"); fi
  done
  case ${#busy[@]} in
    0) doc_ok "ports $HTTP_PORT and $HTTPS_PORT are free for the lab cluster" ;;
    1) doc_bad "something already listens on port ${busy[0]}: stop it, or set HTTP_PORT and HTTPS_PORT in lab.env" ;;
    *) doc_bad "something already listens on ports ${busy[0]} and ${busy[1]}: stop it, or set HTTP_PORT and HTTPS_PORT in lab.env" ;;
  esac
}

doc_inotify() { # kind's known issue on Linux: nodes fail with "too many open files" when these are low
  [[ $(uname -s) == Linux ]] || return 0
  local watches instances
  watches=$(sysctl -n fs.inotify.max_user_watches 2>/dev/null || echo 0)
  instances=$(sysctl -n fs.inotify.max_user_instances 2>/dev/null || echo 0)
  if ((watches < 524288 || instances < 512)); then
    doc_warn "inotify limits are low ($watches watches, $instances instances), so Pods may fail with 'too many open files'." \
      "Raise them: sudo sysctl fs.inotify.max_user_watches=524288 fs.inotify.max_user_instances=512"
  else
    doc_ok "inotify limits: $watches watches, $instances instances"
  fi
}

doc_aks_tools() {
  local v
  if doc_tool az aks "brew install azure-cli (or see https://learn.microsoft.com/cli/azure/install-azure-cli)"; then
    v=$(az version --query '"azure-cli"' -o tsv 2>/dev/null)
    if az account show >/dev/null 2>&1; then doc_ok "Azure CLI $v, logged in"; else doc_warn "Azure CLI $v, not logged in: az login"; fi
  fi
  if doc_tool terraform aks "brew install hashicorp/tap/terraform"; then
    v=$(terraform version 2>/dev/null | doc_version)
    if doc_at_least "$v" "$DOC_TERRAFORM_MIN"; then doc_ok "Terraform $v"; else doc_bad "Terraform $v is too old: install $DOC_TERRAFORM_MIN or newer"; fi
  fi
}

doc_lab() {
  if [[ -n ${TARGET:-} ]]; then
    printf '  target   %s\n' "$TARGET is selected: other commands act on it (change it with ./lab use <target>)"
  else
    printf '  target   %s\n' "none is selected yet: ./lab up local (or aks) creates a cluster and selects it"
  fi
  if ! command -v kind >/dev/null || ! docker info >/dev/null 2>&1; then return; fi
  if ! has_local; then printf '  next     %s\n' "there is no local cluster yet: ./lab up local"; return; fi
  local state
  state=$(docker inspect -f '{{.State.Status}}' "$CP_NODE" 2>/dev/null)
  if [[ $state != running ]]; then
    doc_warn "the local cluster is $state: ./lab start local"
  elif kubectl --kubeconfig "$ROOT/.kube/local.yaml" get --raw /readyz --request-timeout=10s >/dev/null 2>&1; then
    doc_ok "the local cluster is running and its API server answers"
  else
    doc_warn "the local cluster runs, but its API server does not answer. Usually Docker is short of memory: see Troubleshooting in the README"
  fi
}

cmd_doctor() {
  DOC_BAD=0
  echo "This machine"
  doc_ok "Bash $BASH_VERSION"
  echo "Local cluster"
  doc_docker
  doc_local_tools
  doc_ports
  doc_inotify
  echo "AKS"
  doc_aks_tools
  echo "The lab"
  doc_lab
  if ((DOC_BAD)); then
    echo
    echo "Fix the lines marked 'missing', then run ./lab doctor again."
    return 1
  fi
}
