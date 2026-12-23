# shellcheck shell=bash
# Exercise runner. An exercise is a directory: exercises/<exam>/<nn-name>/ with
#   task.md, setup.sh, check.sh, solution.sh, and an optional reset.sh.
# The header of task.md declares metadata; see exercises/README.md.

PROGRESS="$STATE/progress"

meta() { sed -n "s/^$2: *//p" "$1/task.md" | head -1; }
all_exercises() { (cd "$ROOT/exercises" && find . -name task.md | sed 's|^\./||; s|/task.md||' | sort); }

# Accepts 'cka/01-rbac', 'cka/01' or 'cka-01'.
ex_dir() {
  local want=${1:-} m
  [[ -n "$want" ]] || die "which exercise? See: ./lab list"
  if [[ $want =~ ^[a-z]+-[0-9]+$ ]]; then want=${want/-//}; fi
  m=$(all_exercises | grep -E "^$want(-|\$)" || true)
  [[ -n "$m" && $(wc -l <<<"$m") -eq 1 ]] || die "no single exercise matches '$1'. See: ./lab list"
  EX=$m DIR="$ROOT/exercises/$m"
}
supported() {
  if [[ " $(meta "$DIR" targets) " != *" $TARGET "* ]]; then echo "needs the $(meta "$DIR" targets) target"; return 1; fi
  if [[ $(meta "$DIR" needs) == cilium ]] && ! kubectl -n kube-system get ds cilium >/dev/null 2>&1; then
    echo "needs Cilium (LOCAL_CNI=cilium)"; return 1
  fi
}
run() { (cd "$DIR" && bash -c 'set -euo pipefail; source "$1/scripts/lib.sh"; source "$1/scripts/addons.sh"; source "$1/scripts/kubeadm.sh"; source "$1/scripts/router.sh"; source "./$2"' _ "$ROOT" "$1"); }

ex_list() {
  local e d mark last=''
  while read -r e; do
    if [[ -n "${1:-}" && ${e%%/*} != "$1" ]]; then continue; fi
    if [[ ${e%%/*} != "$last" ]]; then last=${e%%/*}; printf '\n%s\n' "$last" | tr '[:lower:]' '[:upper:]'; fi
    d="$ROOT/exercises/$e" mark=' '
    if grep -qx "$e" "$PROGRESS" 2>/dev/null; then mark=x; fi
    printf '  [%s] %-28s %3s min  %-10s %s\n' "$mark" "$e" "$(meta "$d" minutes)" "$(meta "$d" targets)" "$(meta "$d" title)"
  done < <(all_exercises)
}
ex_begin() {
  ex_dir "${1:-}"
  if [[ $(meta "$DIR" disruptive) == yes && -s "${KUBECONFIG:-}" ]]; then ex_reset "$EX" >/dev/null; fi
  require_cluster
  supported || die "cannot run $EX here"
  ex_reset "$EX" >/dev/null
  info "setting up $EX on $TARGET"
  run setup.sh
  echo
  sed '1,/^---$/d' "$DIR/task.md"
}
ex_check() {
  ex_dir "${1:-}"; require_cluster
  if run check.sh; then
    if ! grep -qx "$EX" "$PROGRESS" 2>/dev/null; then echo "$EX" >>"$PROGRESS"; fi
    info "$EX passed. Clean up with: ./lab reset $EX"
  else
    die "$EX is not finished yet"
  fi
}
ex_solution() { ex_dir "${1:-}"; cat "$DIR/solution.sh"; }
ex_reset() {
  ex_dir "${1:-}"
  [[ -s "${KUBECONFIG:-}" ]] || require_cluster
  # Before checking the cluster: the exercise may have left the API server broken, and this repairs it.
  if [[ -f "$DIR/reset.sh" ]]; then run reset.sh; fi
  require_cluster
  kubectl delete namespace "$(meta "$DIR" namespace)" --ignore-not-found --wait
}
# Test one exercise; prints a single result line, plus the log when it fails.
test_one() {
  local why log
  ex_dir "$1"
  log="$STATE/test-${EX//\//-}.log"
  if ! why=$(supported); then echo "SKIP  $EX ($why)"; return 0; fi
  : >"$log"
  if ! (ex_reset "$EX" && run setup.sh) >>"$log" 2>&1; then why="setup failed"
  elif run check.sh >>"$log" 2>&1; then why="check passes before any work"
  elif ! (echo '--- solution' && run solution.sh && run check.sh) >>"$log" 2>&1; then why="solution does not pass"
  elif ! ex_reset "$EX" >>"$log" 2>&1; then why="reset failed"
  else echo "OK    $EX"; return 0; fi
  echo "BAD   $EX: $why"; sed 's/^/      /' "$log"
  ex_reset "$EX" >/dev/null 2>&1 || true
  return 1
}
# Independent exercises run in parallel. Those marked 'disruptive: yes' break
# shared parts of the cluster, so they run afterwards, one at a time.
ex_test() {
  local bad=0 e pids='' p n=0 serial=''
  require_cluster
  if (($# == 0)); then # shellcheck disable=SC2046
    set -- $(all_exercises); fi
  for e in "$@"; do
    ex_dir "$e"
    if [[ $(meta "$DIR" disruptive) == yes ]]; then serial+=" $EX"; continue; fi
    test_one "$EX" & pids+=" $!"
    n=$((n + 1))
    if ((n % ${TEST_JOBS:-2} == 0)); then for p in $pids; do wait "$p" || bad=1; done; pids=''; fi
  done
  for p in $pids; do wait "$p" || bad=1; done
  for e in $serial; do test_one "$e" || bad=1; done
  return "$bad"
}
