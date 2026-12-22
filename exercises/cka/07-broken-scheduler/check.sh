# shellcheck shell=bash
# Ask the scheduler itself. Its mirror Pod's status can lag a manifest change: it may still say Ready
# while no scheduler runs, then say not Ready for a few seconds while the new one passes its startup probe.
eq "the scheduler answers its health check" ok on_node "$CP_NODE" curl -sk --max-time 5 https://127.0.0.1:10259/readyz
eq "pod is running" Running kubectl -n cka-07 get pod stuck -o jsonpath='{.status.phase}'
ok "it was scheduled, not pinned" grep -q Scheduled <<<"$(kubectl -n cka-07 get events --field-selector involvedObject.name=stuck -o jsonpath='{.items[*].reason}')"
finish
