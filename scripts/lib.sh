# shellcheck shell=bash
# Shared configuration and helpers. Sourced by ./lab and by every exercise script.

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck disable=SC1091
if [[ -f "$ROOT/lab.env" ]]; then set -a; source "$ROOT/lab.env"; set +a; fi
# shellcheck disable=SC1091
source "$ROOT/versions.env"

CLUSTER=kubestronaut
LOCAL_WORKERS=${LOCAL_WORKERS:-2}
LOCAL_CNI=${LOCAL_CNI:-cilium}
HTTP_PORT=${HTTP_PORT:-9080}
HTTPS_PORT=${HTTPS_PORT:-9443}
export LOCAL_WORKERS LOCAL_CNI HTTP_PORT HTTPS_PORT

STATE="$ROOT/.state"
mkdir -p "$STATE" "$ROOT/.kube"
chmod 700 "$ROOT/.kube"

die() { echo "error: $*" >&2; exit 1; }
info() { echo "==> $*"; }
need() { for t in "$@"; do command -v "$t" >/dev/null || die "'$t' is not installed (see README: Prerequisites)"; done; }

# Which cluster commands act on: $LAB_TARGET, else the last one selected.
TARGET=${LAB_TARGET:-$(cat "$STATE/target" 2>/dev/null || true)}
set_target() {
  case "$1" in local | aks) ;; *) die "target must be 'local' or 'aks', not '$1'" ;; esac
  TARGET=$1
  # The lab has its own kubeconfigs: ~/.kube/config is never read or changed.
  export KUBECONFIG="$ROOT/.kube/$TARGET.yaml"
}
if [[ -n "$TARGET" ]]; then set_target "$TARGET"; fi

require_cluster() {
  [[ -n "$TARGET" ]] || die "no target selected. Run: ./lab up local   (or: ./lab up aks)"
  [[ -s "$KUBECONFIG" ]] || die "no $TARGET cluster. Run: ./lab up $TARGET"
  kubectl get --raw /readyz --request-timeout=10s >/dev/null 2>&1 ||
    die "the $TARGET cluster is not responding. If you stopped it: ./lab start $TARGET"
}

# --- For exercise scripts ---------------------------------------------------

CP_NODE="$CLUSTER-control-plane"
WORKER_NODE="$CLUSTER-worker"
export CP_NODE WORKER_NODE

# Run a command on a local cluster node (the equivalent of ssh-ing in the exam).
on_node() { local n=$1; shift; docker exec -i "$n" "$@"; }

FAILED=0
# ok "description" command...   Runs the command quietly and reports pass or fail.
ok() {
  local desc=$1; shift
  if "$@" >/dev/null 2>&1; then echo "  PASS  $desc"; else echo "  FAIL  $desc"; FAILED=1; fi
}
# no "description" command...   Passes only when the command fails.
no() {
  local desc=$1; shift
  if "$@" >/dev/null 2>&1; then echo "  FAIL  $desc"; FAILED=1; else echo "  PASS  $desc"; fi
}
# eq "description" expected command...   Passes when the command prints exactly this.
eq() {
  local desc=$1 want=$2 got; shift 2
  got=$("$@" 2>/dev/null) || true
  if [[ "$got" == "$want" ]]; then echo "  PASS  $desc"; else echo "  FAIL  $desc (want '$want', got '$got')"; FAILED=1; fi
}
finish() { exit "$FAILED"; }

# retry SECONDS command...   Retry until it succeeds or time runs out.
retry() {
  local end=$((SECONDS + $1)); shift
  until "$@"; do ((SECONDS < end)) || return 1; sleep 2; done
}
# Call the shared gateway from outside the cluster: web HOST PATH [curl args...]
gateway_ip() { kubectl -n traefik get svc traefik -o jsonpath='{.status.loadBalancer.ingress[0].ip}'; }
web() {
  local host=$1 path=$2 at="127.0.0.1:$HTTP_PORT"; shift 2
  if [[ $TARGET == aks ]]; then at="$(gateway_ip):80"; fi
  curl -sf --max-time 5 --connect-to "::$at" "$@" "http://$host$path"
}
web_tls() {
  local host=$1 path=$2 at="127.0.0.1:$HTTPS_PORT"; shift 2
  if [[ $TARGET == aks ]]; then at="$(gateway_ip):443"; fi
  curl -sfk --max-time 5 --connect-to "::$at" "$@" "https://$host$path"
}
# Name on the certificate served for HOST.
served_cn() { web_tls "$1" "${2:-/}" -v 2>&1 | sed -n 's/.*subject:.*CN *= *//p'; }
self_signed() { # HOST DIR
  openssl req -x509 -newkey rsa:2048 -nodes -days 30 -subj "/CN=$1" -addext "subjectAltName=DNS:$1" \
    -keyout "$2/tls.key" -out "$2/tls.crt" 2>/dev/null
}
new_ns() {
  kubectl create namespace "$1" --dry-run=client -o yaml | kubectl apply -f - >/dev/null
  retry 60 kubectl -n "$1" get serviceaccount default >/dev/null 2>&1 # pods are refused until it exists
}
wait_api() { sleep 5; retry 180 kubectl get --raw /readyz --request-timeout=3s >/dev/null 2>&1; }
