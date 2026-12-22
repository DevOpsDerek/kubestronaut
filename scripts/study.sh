# shellcheck shell=bash
# Study helpers: progress and readiness, flashcards, walkthroughs and a daily routine.

READY_SCORE=85   # percent, well above the 75% pass mark of KCNA and KCSA
READY_MOCK=80    # percent, above the 66-67% pass mark of the hands-on exams

# ---- progress -------------------------------------------------------------------------------

progress_one() {
  local exam=$1 sessions answered right scores last3 labs passed mocks
  printf '\n%s\n' "$(tr '[:lower:]' '[:upper:]' <<<"$exam")"
  sessions=$(awk -F'|' -v e="$exam" '$2==e' "$QUIZ_HISTORY" 2>/dev/null | wc -l | tr -d ' ')
  if ((sessions == 0)); then
    echo "  No quizzes yet. Start with: ./lab quiz $exam"
  else
    read -r answered right < <(awk -F'|' -v e="$exam" '$2==e' "$QUIZ_HISTORY" | tail -n 10 | awk -F'|' '{a+=$5; r+=$4} END{print a+0, r+0}')
    echo "  Quizzes: $sessions so far. Last 10: $right/$answered right ($((answered ? right * 100 / answered : 0))%)"
    echo "  Domains over the last 10 quizzes, weakest first:"
    quiz_domains "$exam" | awk -F'|' '{printf "    %3d%%  %s (%d/%d)\n", $2*100/$3, $1, $2, $3}'
  fi
  if [[ -s "$STATE/quiz-missed-$exam" ]]; then
    echo "  Missed and not yet answered right: $(wc -l <"$STATE/quiz-missed-$exam" | tr -d ' ')   ./lab quiz $exam missed"
  fi
  if [[ -f "$ROOT/cards/$exam.txt" ]]; then
    echo "  Flashcards: $(cards_summary "$exam")"
  fi
  if [[ -d "$ROOT/walkthroughs/$exam" ]]; then
    echo "  Walkthroughs read: $(walk_done "$exam" | wc -l | tr -d ' ')/$(walk_all "$exam" | wc -l | tr -d ' ')"
  fi

  case $exam in
    kcna | kcsa)
      scores=$(awk -F'|' -v e="$exam" '$2==e && $3=="exam" {printf "%d ", $4*100/$6}' "$QUIZ_HISTORY" 2>/dev/null | xargs -n1 2>/dev/null | tail -n 5 | xargs)
      echo "  Exam-mode scores (last 5): ${scores:-none yet}"
      last3=$(xargs -n1 <<<"${scores:-}" | tail -n 3)
      if [[ $(wc -w <<<"$last3") -eq 3 ]] && ! awk -v t=$READY_SCORE '$1 < t {bad=1} END{exit !bad}' <<<"$last3"; then
        echo "  READY: your last 3 exams were all ${READY_SCORE}% or more. Book it."
      else
        echo "  Ready to book after 3 exam-mode scores of ${READY_SCORE}% or more in a row: ./lab quiz $exam exam"
      fi ;;
    *)
      labs=$(all_exercises | grep -c "^$exam/" || true)
      passed=$(grep -c "^$exam/" "$PROGRESS" 2>/dev/null || true)
      echo "  Labs passed: ${passed:-0}/$labs"
      mocks=$(awk -v e="$exam" '$2==e && $3!="quiz" {sub("%","",$3); printf "%d ", $3}' "$STATE/mock-history" 2>/dev/null | xargs -n1 2>/dev/null | tail -n 3 | xargs)
      echo "  Mock exam scores (last 3): ${mocks:-none yet}"
      if [[ $(wc -w <<<"${mocks:-}") -ge 2 ]] && ! xargs -n1 <<<"$mocks" | tail -n 2 | awk -v t=$READY_MOCK '$1 < t {bad=1} END{exit !bad}'; then
        echo "  READY: your last 2 mocks were ${READY_MOCK}% or more. Book it."
      else
        echo "  Ready to book after 2 mock exams of ${READY_MOCK}% or more in a row: ./lab mock $exam"
      fi ;;
  esac
}

cmd_progress() {
  local e
  if [[ -n ${1:-} ]]; then
    [[ -f "$ROOT/quiz/$1.txt" ]] || die "exam must be one of: $(quiz_exams)"
    progress_one "$1"; return
  fi
  for e in kcna kcsa cka ckad ckne cks; do progress_one "$e"; done
}

# ---- flashcards -----------------------------------------------------------------------------
# cards/<exam>.txt holds "front|back". .state/cards-<exam> holds "box|front": box 1 comes up
# first; a card you know moves up a box, a card you miss goes back to box 1.

cards_summary() {
  local total
  total=$(grep -vc '^#' "$ROOT/cards/$1.txt")
  awk -F'|' -v total="$total" 'FILENAME==ARGV[1] {b[$2]=$1; next} /^#/ {next} {n[b[$1] ? b[$1] : 0]++}
    END {printf "%d new, %d learning (box 1-2), %d known (box 3-5) of %d", n[0], n[1]+n[2], n[3]+n[4]+n[5], total}' \
    <(cat "$STATE/cards-$1" 2>/dev/null) "$ROOT/cards/$1.txt"
}

ex_cards() {
  local exam=${1:-} n=${2:-15} file box="$STATE/cards-${1:-}" front back reply known=0 shown=0
  file="$ROOT/cards/$exam.txt"
  [[ -n $exam && -f $file ]] || die "usage: ./lab cards <$( (cd "$ROOT/cards" && ls -- *.txt) | sed 's/\.txt$//' | tr '\n' '|' | sed 's/|$//')> [number]"
  [[ $n =~ ^[1-9][0-9]*$ ]] || die "the second word must be a number"
  touch "$box"
  info "say the answer to yourself, press Enter to see it, then mark it honestly"
  while IFS='|' read -r front back <&3; do
    shown=$((shown + 1))
    printf '\n%s/%s  %s\n' "$shown" "$n" "$front"
    read -r -p '   (Enter to show, q to stop) ' reply || reply=q
    if [[ $reply == q ]]; then shown=$((shown - 1)); break; fi
    printf '   %s\n' "$back"
    read -r -p '   did you know it? (y/n) ' reply || reply=n
    awk -F'|' -v f="$front" -v ok="$reply" 'BEGIN{OFS="|"}
      $2==f {found=1; $1 = (ok ~ /^[yY]/) ? ($1 < 5 ? $1 + 1 : 5) : 1} {print}
      END {if (!found) print ((ok ~ /^[yY]/) ? 2 : 1), f}' "$box" >"$box.new" && mv "$box.new" "$box"
    if [[ $reply == [yY]* ]]; then known=$((known + 1)); fi
  done 3< <(awk -F'|' -v seed="$RANDOM$RANDOM" 'BEGIN{srand(seed)} FILENAME==ARGV[1] {b[$2]=$1; next} /^#/ {next}
      {printf "%d%f\t%s\n", (b[$1] ? b[$1] : 1), rand(), $0}' "$box" "$file" | sort -n | cut -f2- | head -n "$n")
  if ((shown)); then printf '\nKnew %s of %s. %s\n' "$known" "$shown" "$(cards_summary "$exam")"; fi
}

# ---- walkthroughs ---------------------------------------------------------------------------
# walkthroughs/<exam>/NN-name.md: guided looks at a real cluster. Read ones are kept in .state/walks.

walk_all() { (cd "$ROOT/walkthroughs/$1" 2>/dev/null && ls -- *.md 2>/dev/null) | grep -v '^README' | sed 's/\.md$//'; }
walk_done() { grep "^$1/" "$STATE/walks" 2>/dev/null | cut -d/ -f2; }

ex_walk() {
  local exam=${1:-} which=${2:-next} w f
  [[ -n $exam && -d "$ROOT/walkthroughs/$exam" ]] ||
    die "usage: ./lab walk <$(find "$ROOT/walkthroughs" -mindepth 1 -maxdepth 1 -type d -exec basename {} \; | sort | paste -sd'|' -)> [list|number]"
  if [[ $which == list ]]; then
    while read -r w; do
      if walk_done "$exam" | grep -qx "$w"; then f=x; else f=' '; fi
      printf '  [%s] %s\n' "$f" "$w"
    done < <(walk_all "$exam")
    return
  fi
  if [[ $which == next ]]; then
    w=$(walk_all "$exam" | grep -vxF -f <(walk_done "$exam"; echo '-') | head -n 1)
    [[ -n $w ]] || { info "you have read every $exam walkthrough. Repeat one with: ./lab walk $exam <number>"; return; }
  else
    w=$(walk_all "$exam" | grep "^0*$which-" | head -n 1)
    [[ -n $w ]] || die "no walkthrough $which; see ./lab walk $exam list"
  fi
  grep -v '^<!-- test: ' "$ROOT/walkthroughs/$exam/$w.md"   # hide notes for scripts/test-walkthroughs.sh
  if ! grep -qx "$exam/$w" "$STATE/walks" 2>/dev/null; then echo "$exam/$w" >>"$STATE/walks"; fi
  echo
  info "run the commands above in another terminal: ./lab shell"
}

# ---- daily routine --------------------------------------------------------------------------

cmd_today() {
  local exam=${1:-$(cat "$STATE/focus" 2>/dev/null || echo kcna)} next step=3
  [[ -f "$ROOT/quiz/$exam.txt" ]] || die "exam must be one of: $(quiz_exams)"
  echo "$exam" >"$STATE/focus"
  info "today's $exam session (change the exam with: ./lab today <exam>)"
  echo; info "1. Twenty questions on your weak spots"
  ex_quiz "$exam" weak 20
  if [[ -f "$ROOT/cards/$exam.txt" ]]; then
    echo; info "2. Ten flashcards"
    ex_cards "$exam" 10
  fi
  echo
  if [[ -d "$ROOT/walkthroughs/$exam" ]]; then
    next=$(walk_all "$exam" | grep -vxF -f <(walk_done "$exam"; echo '-') | head -n 1 || true)
    if [[ -n $next ]]; then
      info "$step. On a cluster, read and try: ./lab walk $exam   (next: $next)"
      step=$((step + 1))
    fi
  fi
  next=$(all_exercises | grep "^$exam/" | grep -vxF -f <(cat "$PROGRESS" 2>/dev/null; echo '-') | head -n 1 || true)
  if [[ -n $next ]]; then info "$step. On a cluster, do one lab: ./lab begin $next"; fi
  progress_one "$exam"
}
