# shellcheck shell=bash
d="$ROOT/work/ckad-18"
pod() { kubectl -n ckad-18 get pods -l "app=$1" -o jsonpath='{.items[0].metadata.name}'; }
eq "top-memory.txt names the Pod that uses the most memory" "$(pod cache)" cat "$d/top-memory.txt"
eq "most-restarts.txt names the Pod that restarted most" "$(pod worker)" cat "$d/most-restarts.txt"
eq "error.txt holds the error line from the last crash" "error: queue unreachable after 3 attempts" cat "$d/error.txt"
finish
