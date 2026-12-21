# shellcheck shell=bash
# Multiple-choice practice for KCNA and KCSA. Questions are in quiz/<exam>.txt; see quiz/README.md.
# Options are shuffled every time, so that you learn the answer and not its letter.

ex_quiz() {
  local exam=${1:-} mode=${2:-10} file="$ROOT/quiz/${1:-}.txt" missed="$STATE/quiz-missed-${1:-}"
  local n minutes=0 right=0 asked=0 start log line domain q key why reply opts letters=abcd i correct
  [[ -n "$exam" && -f "$file" ]] || die "usage: ./lab quiz <kcna|kcsa> [number|missed|exam]"
  touch "$missed"
  case "$mode" in
    missed) n=1000; [[ -s "$missed" ]] || die "no missed questions for $exam" ;;
    exam) n=60 minutes=90 ;;
    *) [[ "$mode" =~ ^[1-9][0-9]*$ ]] || die "the second word must be a number, 'missed' or 'exam'"; n=$mode ;;
  esac
  log=$(mktemp) start=$(date +%s)
  if ((minutes)); then info "$minutes minutes, no feedback until the end, nothing may be looked up. pressing Enter skips a question, which counts as wrong"; fi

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
  done 3< <(grep -v '^#' "$file" | if [[ $mode == missed ]]; then
    awk -F'|' 'NR==FNR{m[$0]; next} $2 in m' "$missed" -; else cat; fi | shuffle | head -n "$n")

  if ((asked == 0)); then rm "$log"; return; fi
  if ((minutes)); then
    printf '\nWhat you missed:\n'
    awk -F'|' '$2=="0"{printf "- %s\n    %s. %s\n", $3, $4, $5}' "$log"
  fi
  printf '\nScore: %s/%s (%s%%)\n' "$right" "$asked" "$((right * 100 / asked))"
  awk -F'|' '{t[$1]++; r[$1]+=$2} END{for (d in t) printf "  %3d%%  %s (%d/%d)\n", r[d]*100/t[d], d, r[d], t[d]}' "$log" | sort -n
  if ((minutes)); then
    if ((asked < n)); then echo "You did not reach every question: over all $n, that is $((right * 100 / n))%."; fi
    echo "$(date +%F) $exam quiz $((right * 100 / n))% minutes=$((($(date +%s) - start) / 60))/$minutes" >>"$STATE/mock-history"
  fi
  if [[ -s "$missed" ]]; then echo "Repeat the $(wc -l <"$missed" | tr -d ' ') you have missed: ./lab quiz $exam missed"; fi
  rm "$log"
}
