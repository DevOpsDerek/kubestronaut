#!/usr/bin/env bash
# Runs walkthroughs the way a student would, against the local kind cluster, and fails if one looks broken.
#
#   scripts/test-walkthroughs.sh walkthroughs/cka/04-why-pending.md [more.md ...]
#
# - The ```bash blocks of each file run in order, in one shell, so variables carry over between blocks.
# - The namespace "walk" (every whole word "walk", with "_" counted as a word break, as in /var/log/pods/walk_POD_UID)
#   becomes wt-<exam>-<name>, so runs do not collide.
# - A block whose first line is "# on the node: ./lab node NAME" runs inside that kind node (docker exec).
# - "./lab" in a block is this repository's lab script, as when a student runs the block from the repository.
# - Lines that watch (kubectl ... -w) or need a terminal (-it) are skipped; ```text blocks are never run.
# - Errors a walkthrough shows on purpose (Forbidden, connection refused, a Pod that cannot start) are fine. The run
#   fails on signs of a broken walkthrough: a wait that timed out, an unknown flag or command, YAML that does not
#   parse, a jq error, kubectl unable to reach the API server, a kubeadm init or join that failed. A walkthrough
#   that times out on purpose says so in a comment that ./lab walk hides:
#       <!-- test: allow "timed out waiting for the condition" -->
# Each file's full output goes to .state/walk-tests/<exam>-<name>.log.
set -uo pipefail
ROOT=$(cd "$(dirname "$0")/.." && pwd)
export KUBECONFIG=${KUBECONFIG:-$ROOT/.kube/local.yaml}
logs=$ROOT/.state/walk-tests
mkdir -p "$logs"

red_flags='timed out waiting for the condition|command not found|unknown (flag|shorthand flag|command)|error: (error parsing|error validating|unable to recognize|resource mapping not found)|error converting YAML|syntax error|Unable to connect to the server|The connection to the server .* was refused|no matches for kind|jq: error|unbound variable|cannot unmarshal|error execution phase|kubeadm (init|join) failed'

# Turns a walkthrough into a bash script.
to_script() { # file namespace
  awk '
    function flush() {
      if (!nblk) return
      if (node != "") {
        printf "echo \"--- block %d (node %s)\"\n", nblk, node
        printf "docker exec -i %s sh -c '"'"'cat > /tmp/kubestronaut-block.sh'"'"' <<'"'"'__WALK_NODE_BLOCK__'"'"'\n%s__WALK_NODE_BLOCK__\n", node, body
        printf "docker exec %s bash /tmp/kubestronaut-block.sh </dev/null\n", node
      } else {
        printf "echo \"--- block %d\"\n%s", nblk, body
      }
      body = ""; node = ""
    }
    /^```bash$/ { on = 1; nblk++; first = 1; next }
    /^```$/     { if (on) flush(); on = 0; next }
    on {
      if (first && match($0, /^# on the node: \.\/lab node [a-z0-9-]+/)) { n = split($0, a, " "); node = a[n]; first = 0; next }
      first = 0
      if ($0 ~ /^kubectl .* (-w|--watch)($| )/ || $0 ~ /(^| )-it /) next
      body = body $0 "\n"
    }' "$1" | sed -E "s/(^|[^A-Za-z0-9])walk([^A-Za-z0-9]|$)/\1$2\2/g; s/(^|[^A-Za-z0-9])walk([^A-Za-z0-9]|$)/\1$2\2/g"
}

run_one() { # file
  local rel=$1 f exam name ns log allow rc start script
  f=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
  exam=$(basename "$(dirname "$f")") name=$(basename "$f" .md)
  ns=wt-$(printf '%s' "$exam-$name" | tr -cd 'a-z0-9-' | cut -c1-40 | sed 's/-*$//')
  log=$logs/$exam-$name.log
  # Wait for a namespace left over from an earlier run to go away first.
  kubectl wait --for=delete "namespace/$ns" --timeout=180s >/dev/null 2>&1 || true
  # Give a new namespace a moment to get its default ServiceAccount, as a person typing would.
  script=$(to_script "$f" "$ns" | sed -E "s/^(kubectl create namespace [^ ;]+)$/\1; for i in \$(seq 30); do kubectl -n $ns get serviceaccount default >\/dev\/null 2>\&1 \&\& break; sleep 1; done/")
  grep -q '^echo "--- block' <<<"$script" || { echo "FAIL $rel: no bash blocks to run"; return 1; }
  start=$(date +%s)
  local tmp
  tmp=$(mktemp -d)
  printf '#!/usr/bin/env bash\nexec "%s/lab" "$@"\n' "$ROOT" >"$tmp/lab" && chmod +x "$tmp/lab"
  (cd "$tmp" && bash -c "$script" 2>&1) >"$log"
  rc=$?
  rm -rf "$tmp"
  kubectl delete namespace "$ns" --wait=false >/dev/null 2>&1 || true
  allow=$(sed -nE 's/^<!-- test: allow "(.*)" -->$/\1/p' "$f" | paste -sd'|' -)
  local hits
  hits=$(grep -nE "$red_flags" "$log" | { if [[ -n $allow ]]; then grep -vE "$allow"; else cat; fi; } || true)
  if [[ -n $hits ]]; then
    printf 'FAIL %s (%ss)\n%s\n' "$rel" "$(($(date +%s) - start))" "$hits" | sed '2,$s/^/     /'
    echo "     full output: $log"
    return 1
  fi
  printf 'ok   %s (%ss, last exit %s)\n' "$rel" "$(($(date +%s) - start))" "$rc"
}

(($#)) || { sed -n '2,17p' "$0" | sed 's/^# \{0,1\}//'; exit 2; }
kubectl get --raw /readyz >/dev/null 2>&1 || { echo "no cluster: run ./lab up local first" >&2; exit 1; }
failed=0
for f in "$@"; do
  [[ -f $f ]] || { echo "FAIL $f: no such file"; failed=1; continue; }
  run_one "$f" || failed=1
done
exit "$failed"
