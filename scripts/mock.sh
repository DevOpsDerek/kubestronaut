# shellcheck shell=bash
# Timed mock exams. A blueprint (mock/<exam>.txt) gives each domain its official weight and the
# exercises to draw from. State lives in .state/mock/: 'info' and 'tasks', one line per task:
#   exercise|points|part|baseline|score|status      (status: waiting, open or done)
#
# Part 1 tasks are independent and all open at once. Part 2 tasks break shared parts of the cluster,
# so they open one at a time at the end, with ./lab mock next.

MOCK="$STATE/mock"
MOCK_MINUTES=${MOCK_MINUTES:-120}

mock_active() { [[ -f "$MOCK/tasks" ]] || die "no mock exam is running. Start one with: ./lab mock <cka|ckad|cks|ckne>"; }
mock_info() { sed -n "s/^$1=//p" "$MOCK/info"; }
mock_field() { awk -F'|' -v n="$1" -v f="$2" 'NR==n{print $f}' "$MOCK/tasks"; }
mock_set() { # line field value
  awk -F'|' -v OFS='|' -v n="$1" -v f="$2" -v v="$3" 'NR==n{$f=v} {print}' "$MOCK/tasks" >"$MOCK/tasks.new"
  mv "$MOCK/tasks.new" "$MOCK/tasks"
}
mock_count() { wc -l <"$MOCK/tasks" | tr -d ' '; }
mock_left() { echo $(((($(mock_info start) + $(mock_info minutes) * 60) - $(date +%s)) / 60)); }
# An unreachable cluster normally means it is stopped, and grading would wrongly score zero. But in
# part 2 the candidate may have broken the API server, and that has to be gradable.
mock_reachable() {
  set_target "$(mock_info target)"
  if ! grep -q '|2|.*open$' "$MOCK/tasks"; then require_cluster; fi
}
# Refuse commands that would give away or disturb a running mock exam.
mock_guard() { # command [exercise]
  local id
  if [[ ! -f "$MOCK/info" ]]; then return; fi
  if [[ $1 != test ]]; then
    ex_dir "${2:-}"
    id=${EX%%-*} id=${id/\//-} # cka/03-broken-app -> cka-03
    if ! grep -qE "^$id\|.*(open|waiting)\$" "$MOCK/tasks"; then return; fi
  fi
  die "a mock exam is running. Finish it first: ./lab mock finish (or give up: ./lab mock end)"
}
shuffle() { awk 'BEGIN{srand('"$RANDOM$RANDOM"')} {print rand() "\t" $0}' | sort -n | cut -f2-; }

# Print "passed total" for an exercise's checks.
mock_checks() {
  ex_dir "$1"
  local out
  out=$(run check.sh 2>/dev/null) || true
  echo "$(grep -c '^  PASS' <<<"$out" || true) $(grep -cE '^  (PASS|FAIL)' <<<"$out" || true)"
}

# Set up task N and note how many checks pass before any work, so that they earn no points.
mock_open() {
  ex_dir "$(mock_field "$1" 1)"
  (ex_reset "$EX" && run setup.sh) >"$MOCK/setup-$1.log" 2>&1 || return 1
}

mock_print() { # N
  ex_dir "$(mock_field "$1" 1)"
  printf '\n────────────────────────────────────────────────────────────\n'
  printf 'TASK %s   (%s points)   namespace: %s\n' "$1" "$(mock_field "$1" 2)" "$(meta "$DIR" namespace)"
  # Leave out the title: it often names the solution.
  sed '1,/^---$/d; /^# /d' "$DIR/task.md"
}

mock_grade() { # N
  local pass total base
  read -r pass total <<<"$(mock_checks "$(mock_field "$1" 1)")"
  base=$(mock_field "$1" 4)
  mock_set "$1" 5 "$(awk -v p="$pass" -v t="$total" -v b="$base" -v w="$(mock_field "$1" 2)" \
    'BEGIN{s = (t > b) ? (p - b) / (t - b) : 0; if (s < 0) s = 0; printf "%.1f", s * w}')"
  mock_set "$1" 6 "done"
}

mock_start() {
  local exam=$1 file="$ROOT/mock/$1.txt" weight count pool picks e n part used=' ' got i
  [[ -f "$file" ]] || die "mock exams exist for: cka ckad cks ckne"
  [[ ! -f "$MOCK/tasks" ]] || die "a mock exam is already running. See ./lab mock status, or give up with ./lab mock end"
  rm -rf "$MOCK"; mkdir -p "$MOCK"
  while IFS='|' read -r weight count _ pool; do
    picks='' got=0
    while read -r e; do
      if ((got >= count)); then break; fi
      if [[ $used == *" $e "* ]]; then continue; fi
      ex_dir "$e"
      if ! supported >/dev/null; then continue; fi
      picks+=" $e" used+="$e " got=$((got + 1))
    done < <(tr ' ' '\n' <<<"$pool" | shuffle)
    for e in $picks; do
      ex_dir "$e"
      part=1; if [[ $(meta "$DIR" disruptive) == yes ]]; then part=2; fi
      echo "$e|$(awk -v w="$weight" -v n="$got" 'BEGIN{print w / n}')|$part|0|0|waiting" >>"$MOCK/draft"
    done
  done < <(grep -v '^#' "$file")
  # Scale to 100 points, shuffle, and put the disruptive tasks last.
  awk -F'|' -v OFS='|' 'NR==FNR{t+=$2; next} {$2=sprintf("%.1f", $2 * 100 / t); print}' "$MOCK/draft" "$MOCK/draft" |
    shuffle | sort -s -t'|' -k3,3n >"$MOCK/preparing"
  mv "$MOCK/preparing" "$MOCK/tasks"
  n=$(mock_count)
  info "preparing $n tasks on $TARGET. The clock starts when they are ready"
  for ((i = 1; i <= n; i++)); do
    if [[ $(mock_field "$i" 3) != 1 ]]; then continue; fi
    if ! mock_open "$i"; then
      cat "$MOCK/setup-$i.log" >&2
      cmd_mock end >/dev/null 2>&1 || true
      die "a task could not be set up, so the mock was cancelled"
    fi
    mock_set "$i" 6 open
  done
  for ((i = 1; i <= n; i++)); do
    if [[ $(mock_field "$i" 6) == open ]]; then
      read -r got _ <<<"$(mock_checks "$(mock_field "$i" 1)")"
      mock_set "$i" 4 "$got"
    fi
  done
  printf 'exam=%s\nminutes=%s\ntarget=%s\nstart=%s\n' "$exam" "$MOCK_MINUTES" "$TARGET" "$(date +%s)" >"$MOCK/info"
  cmd_mock tasks
  cat <<TXT

────────────────────────────────────────────────────────────
$MOCK_MINUTES minutes, starting now. Work in ./lab shell and use only the documentation the exam allows.
  ./lab mock tasks     show the tasks again       ./lab mock status    time left
TXT
  if grep -q '|2|' "$MOCK/tasks"; then
    echo "  ./lab mock next      lock in these answers and open the next part ($(grep -c '|2|' "$MOCK/tasks") more)"
  fi
  echo "  ./lab mock finish    end the exam and see your score"
}

cmd_mock() {
  local i n late score
  case "${1:-}" in
    cka | ckad | cks | ckne) require_cluster; mock_start "$1" ;;
    tasks)
      mock_active
      for ((i = 1; i <= $(mock_count); i++)); do
        if [[ $(mock_field "$i" 6) == open ]]; then mock_print "$i"; fi
      done
      ;;
    status)
      mock_active
      echo "$(mock_info exam) mock on $(mock_info target): $(mock_left) minutes left"
      echo "tasks: $(grep -c 'open$' "$MOCK/tasks") open, $(grep -c 'done$' "$MOCK/tasks") locked in, $(grep -c 'waiting$' "$MOCK/tasks") to come"
      ;;
    next)
      mock_active; mock_reachable
      n=$(awk -F'|' '$6=="waiting"{print NR; exit}' "$MOCK/tasks")
      [[ -n "$n" ]] || die "there are no more tasks. End the exam with: ./lab mock finish"
      info "grading the open tasks; they cannot be changed after this"
      mock_close
      info "preparing the next task"
      mock_open "$n" || { cat "$MOCK/setup-$n.log" >&2; die "the task could not be set up. Try again with: ./lab mock next"; }
      mock_set "$n" 6 open
      read -r score _ <<<"$(mock_checks "$(mock_field "$n" 1)")"
      mock_set "$n" 4 "$score"
      cmd_mock tasks
      ;;
    finish)
      mock_active; mock_reachable
      late=$(mock_left)
      info "grading"
      mock_close
      printf '\n%-6s %-8s %-10s %s\n' TASK SCORE EXERCISE TITLE
      for ((i = 1; i <= $(mock_count); i++)); do
        ex_dir "$(mock_field "$i" 1)"
        printf '%-6s %-8s %-10s %s\n' "$i" "$(mock_field "$i" 5)/$(mock_field "$i" 2)" "$(mock_field "$i" 1)" "$(meta "$DIR" title)"
      done
      score=$(awk -F'|' '{s += $5} END{printf "%.0f", s}' "$MOCK/tasks")
      printf '\nScore: %s%%' "$score"
      case "$(mock_info exam)" in
        cka | ckad) echo "   (the real exam needs 66%)" ;;
        cks) echo "   (the real exam needs 67%)" ;;
        *) echo "   (no passing score is published for CKNE)" ;;
      esac
      if ((late < 0)); then echo "You were $((-late)) minutes over time, so read this score as practice only."; fi
      echo "$(date +%F) $(mock_info exam) $score% minutes=$(($(mock_info minutes) - late))/$(mock_info minutes)" >>"$STATE/mock-history"
      echo "Redo what you missed: ./lab begin <exercise>. Past results: ./lab mock history"
      rm -rf "$MOCK"
      ;;
    end)
      [[ -f "$MOCK/tasks" ]] || die "no mock exam is running"
      for ((i = 1; i <= $(mock_count); i++)); do
        if [[ $(mock_field "$i" 6) != "done" ]]; then ex_reset "$(mock_field "$i" 1)" >/dev/null; fi
      done
      rm -rf "$MOCK"
      info "mock exam cancelled, nothing was scored"
      ;;
    history) cat "$STATE/mock-history" 2>/dev/null || echo "no mock exams finished yet" ;;
    *) die "usage: ./lab mock <cka|ckad|cks|ckne|tasks|status|next|finish|end|history>" ;;
  esac
}

# Grade every open task, then clean them up.
mock_close() {
  local i
  for ((i = 1; i <= $(mock_count); i++)); do
    if [[ $(mock_field "$i" 6) == open ]]; then mock_grade "$i"; echo "$i" >>"$MOCK/closing"; fi
  done
  if [[ ! -f "$MOCK/closing" ]]; then return; fi
  while read -r i <&4; do ex_reset "$(mock_field "$i" 1)" >/dev/null; done 4<"$MOCK/closing"
  rm "$MOCK/closing"
}
