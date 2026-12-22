#!/usr/bin/env bash
# Checks the quiz banks, flashcards and walkthroughs. Run by CI; run it yourself after adding questions.
set -euo pipefail
cd "$(dirname "$0")/.."
bad=0

for f in quiz/*.txt; do
  awk -F'|' -v f="$f" '
    /^#/ || /^$/ { next }
    { n++ }
    NF != 8 { printf "%s:%d: %d fields, expected 8\n", f, NR, NF; bad=1; next }
    $7 !~ /^[abcd]$/ { printf "%s:%d: answer must be a, b, c or d\n", f, NR; bad=1 }
    { for (i = 1; i <= 8; i++) if ($i ~ /^ *$/) { printf "%s:%d: field %d is empty\n", f, NR, i; bad=1 } }
    { delete o; for (i = 3; i <= 6; i++) { k = tolower($i); if (k in o) { printf "%s:%d: option repeated: %s\n", f, NR, $i; bad=1 }; o[k] } }
    { k = tolower($2); gsub(/[^a-z0-9]/, "", k); if (k in q) { printf "%s:%d: same question as line %d\n", f, NR, q[k]; bad=1 } else q[k] = NR }
    $8 ~ /(^|[^a-z])(option|answer) [abcd]([^a-z]|$)/ { printf "%s:%d: the explanation names an option by letter; options are shuffled\n", f, NR; bad=1 }
    { d[$1]++ }
    { a = 2 + index("abcd", $7); l = length($a); top = 1
      for (i = 3; i <= 6; i++) if (i != a && length($i) >= l) top = 0
      longest += top }
    END { printf "%-16s %4d questions:", f, n; for (k in d) printf " %s %d,", k, d[k]; print ""
          # If the right answer is usually the longest option, you can pass without knowing anything.
          if (n && longest * 100 / n > 50) { printf "%s: the correct option is the longest in %d%% of questions (max 50%%); lengthen some wrong options\n", f, longest * 100 / n; bad=1 }
          exit bad }
  ' "$f" || bad=1
done

for f in cards/*.txt; do
  [[ -e $f ]] || continue
  awk -F'|' -v f="$f" '
    /^#/ || /^$/ { next }
    { n++ }
    NF != 2 { printf "%s:%d: %d fields, expected 2\n", f, NR, NF; bad=1; next }
    $1 in s { printf "%s:%d: same card as line %d\n", f, NR, s[$1]; bad=1 }
    { s[$1] = NR }
    END { printf "%-16s %4d cards\n", f, n; exit bad }
  ' "$f" || bad=1
done

for d in walkthroughs/*/; do
  for f in "$d"*.md; do
    [[ -e $f ]] || continue
    [[ $(basename "$f") == README.md ]] && continue
    [[ $(basename "$f") =~ ^[0-9]{2}-[a-z0-9-]+\.md$ ]] || { echo "$f: name must look like 01-some-topic.md"; bad=1; }
    [[ $(head -n 1 "$f") == '# '* ]] || { echo "$f: must start with a '# ' heading"; bad=1; }
    grep -q '^Exam domain: ' "$f" || { echo "$f: needs an 'Exam domain:' line"; bad=1; }
    grep -q '^Check yourself:' "$f" || { echo "$f: needs a 'Check yourself:' list"; bad=1; }
    if grep -q 'create namespace' "$f" && ! grep -q '^Clean up' "$f"; then
      echo "$f: creates a namespace but has no 'Clean up'"; bad=1
    fi
    (($(grep -c '^```' "$f") % 2 == 0)) || { echo "$f: a code block is not closed"; bad=1; }
  done
done

# Every "./lab begin <id>" and "./lab walk <exam> <n>" in the docs must point at something that exists.
while read -r id; do
  compgen -G "exercises/${id%-*}/${id##*-}-*/task.md" >/dev/null || { echo "./lab begin $id: no such exercise"; bad=1; }
done < <(grep -rhoE '\./lab (begin|test) [a-z]+-[0-9]{2}' --include='*.md' --exclude-dir=.git . | awk '{ print $3 }' | sort -u)
while read -r exam n; do
  compgen -G "walkthroughs/$exam/$(printf '%02d' "$((10#$n))")-*.md" >/dev/null ||
    { echo "./lab walk $exam $n: no such walkthrough"; bad=1; }
done < <(grep -rhoE '\./lab walk [a-z]+ [0-9]+' --include='*.md' --exclude-dir=.git . | awk '{ print $3, $4 }' | sort -u)

# Relative links in Markdown must point at files that exist.
while IFS= read -r hit; do
  file=${hit%%:*} target=${hit#*](} target=${target%)} target=${target%%#*}
  [[ -z $target || $target == *://* || $target == mailto:* ]] && continue
  # A path that climbs above the repository is a GitHub web link, such as ../../security/advisories/new.
  ups=$(grep -o '\.\./' <<<"$target" | wc -l) depth=$(tr -cd / <<<"${file#./}" | wc -c)
  ((ups > depth)) && continue
  [[ -e $(dirname "$file")/$target ]] || { echo "$file: broken link to $target"; bad=1; }
done < <(grep -rnoE '\]\([^) ]+\)' --include='*.md' --exclude-dir=.git . | sed -E 's/^([^:]+):[0-9]+:/\1:/')

exit "$bad"
