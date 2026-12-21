# shellcheck shell=bash
# Multiple-choice practice. Questions are in quiz/<exam>.txt; see quiz/README.md.
# Options are shuffled every time, so that you learn the answer and not its letter.
# Every quiz is recorded in .state/quiz-history, which ./lab progress and weak mode read:
#   date|exam|mode|right|asked|out of|Domain=right/asked;Domain=right/asked...

QUIZ_HISTORY="$STATE/quiz-history"
quiz_exams() { (cd "$ROOT/quiz" && ls -- *.txt) | sed 's/\.txt$//' | tr '\n' ' ' | sed 's/ $//'; }

# Accuracy per domain over the last 10 quizzes of an exam: "domain|right|asked", weakest first.
quiz_domains() {
  [[ -s $QUIZ_HISTORY ]] || return 0
  awk -F'|' -v e="$1" '$2==e' "$QUIZ_HISTORY" | tail -n 10 | awk -F'|' '{
    n = split($7, d, ";")
    for (i = 1; i <= n; i++) { split(d[i], kv, "="); split(kv[2], rt, "/"); r[kv[1]] += rt[1]; t[kv[1]] += rt[2] }
  } END { for (k in t) if (t[k]) printf "%s|%d|%d|%.3f\n", k, r[k], t[k], r[k]/t[k] }' | sort -t'|' -k4,4n | cut -d'|' -f1-3
}

# Weak mode order: missed questions first, then the weakest domains, then the rest; random within each.
weak_order() {
  local exam=$1 missed=$2
  awk -F'|' -v seed="$RANDOM$RANDOM" '
    BEGIN { srand(seed) }
    FILENAME == ARGV[1] { m[$0]; next }
    FILENAME == ARGV[2] { acc[$1] = $2 / $3; next }
    /^#/ { next }
    { if ($2 in m) s = -1 + rand() * 0.5; else if ($1 in acc) s = acc[$1] + rand() * 0.25; else s = rand() * 0.25
      printf "%f\t%s\n", s, $0 }
  ' "$missed" <(quiz_domains "$exam") "$ROOT/quiz/$exam.txt" | sort -n | cut -f2-
}

ex_quiz() {
  local exam=${1:-} mode=${2:-10} file="$ROOT/quiz/${1:-}.txt" missed="$STATE/quiz-missed-${1:-}"
  local n minutes=0 right=0 asked=0 start log line domain q key why reply opts letters=abcd i correct out_of label
  [[ -n "$exam" && -f "$file" ]] || die "usage: ./lab quiz <$(quiz_exams | tr ' ' '|')> [number|weak [number]|missed|exam]"
  touch "$missed"
  case "$mode" in
    missed) n=1000; [[ -s "$missed" ]] || die "no missed questions for $exam" ;;
    weak) n=${3:-20}; [[ "$n" =~ ^[1-9][0-9]*$ ]] || die "usage: ./lab quiz $exam weak [number]" ;;
    exam)
      case $exam in kcna | kcsa) n=60 minutes=90 ;;
        *) die "$exam is a hands-on exam: use './lab mock $exam' for the timed exam. The quiz checks concepts and commands." ;;
      esac ;;
    *) [[ "$mode" =~ ^[1-9][0-9]*$ ]] || die "the second word must be a number, 'weak', 'missed' or 'exam'"; n=$mode ;;
  esac
  log=$(mktemp) start=$(date +%s)
  if ((minutes)); then info "$minutes minutes, no feedback until the end, nothing may be looked up. pressing Enter skips a question, which counts as wrong"; fi
  if [[ $mode == weak ]]; then
    info "weak spots first: questions you have missed, then your weakest domains"
  fi

  while IFS= read -r line <&3; do
    IFS='|' read -r domain q _ _ _ _ key why <<<"$line"
    correct=$(cut -d'|' -f"$((3 + $(tr abcd 0123 <<<"$key")))" <<<"$line")
    opts=$(cut -d'|' -f3-6 <<<"$line" | tr '|' '\n' | shuffle)
    asked=$((asked + 1))
    printf '\n%s. [%s] %s\n' "$asked" "$domain" "$q"
    i=0
    while IFS= read -r reply; do printf '   %s) %s\n' "${letters:i:1}" "$reply"; i=$((i + 1)); done <<<"$opts"
    read -r -p '   answer (a-d, q to stop): ' reply || reply=q
    reply=$(tr '[:upper:]' '[:lower:]' <<<"$reply" | tr -d ' ')
    if [[ $reply == q ]]; then asked=$((asked - 1)); break; fi
    if ((minutes && $(date +%s) - start > minutes * 60)); then
      asked=$((asked - 1)); echo; echo "Time is up."; break
    fi
    i=-1; case "$reply" in a) i=1 ;; b) i=2 ;; c) i=3 ;; d) i=4 ;; esac
    if ((i > 0)) && [[ $(sed -n "${i}p" <<<"$opts") == "$correct" ]]; then
      right=$((right + 1)); echo "$domain|1" >>"$log"
      grep -vxF -- "$q" "$missed" >"$missed.new" || true; mv "$missed.new" "$missed"
      if ! ((minutes)); then echo "   Correct. $why"; fi
    else
      echo "$domain|0|$q|$correct|$why" >>"$log"
      if ! grep -qxF -- "$q" "$missed"; then echo "$q" >>"$missed"; fi
      if ! ((minutes)); then echo "   No. It is: $correct. $why"; fi
    fi
  done 3< <(case $mode in
    weak) weak_order "$exam" "$missed" ;;
    missed) grep -v '^#' "$file" | awk -F'|' 'NR==FNR{m[$0]; next} $2 in m' "$missed" - | shuffle ;;
    *) grep -v '^#' "$file" | shuffle ;;
  esac | head -n "$n")

  if ((asked == 0)); then rm "$log"; return; fi
  if ((minutes)); then
    printf '\nWhat you missed:\n'
    awk -F'|' '$2=="0"{printf "- %s\n    %s. %s\n", $3, $4, $5}' "$log"
  fi
  printf '\nScore: %s/%s (%s%%)\n' "$right" "$asked" "$((right * 100 / asked))"
  awk -F'|' '{t[$1]++; r[$1]+=$2} END{for (d in t) printf "  %3d%%  %s (%d/%d)\n", r[d]*100/t[d], d, r[d], t[d]}' "$log" | sort -n
  # An exam counts every question, answered or not; other modes count what you answered.
  out_of=$asked
  if ((minutes)); then
    out_of=$n
    if ((asked < n)); then echo "You did not reach every question: over all $n, that is $((right * 100 / n))%."; fi
    echo "$(date +%F) $exam quiz $((right * 100 / n))% minutes=$((($(date +%s) - start) / 60))/$minutes" >>"$STATE/mock-history"
  fi
  label=$mode
  if [[ $mode =~ ^[0-9]+$ ]]; then label=practice; fi
  printf '%s|%s|%s|%s|%s|%s|%s\n' "$(date +%F)" "$exam" "$label" "$right" "$asked" "$out_of" \
    "$(awk -F'|' '{t[$1]++; r[$1]+=$2} END{for (d in t) printf "%s%s=%d/%d", (s++ ? ";" : ""), d, r[d], t[d]}' "$log")" >>"$QUIZ_HISTORY"
  if [[ -s "$missed" ]]; then echo "Repeat the $(wc -l <"$missed" | tr -d ' ') you have missed: ./lab quiz $exam missed"; fi
  echo "See your trend: ./lab progress $exam"
  rm "$log"
}
