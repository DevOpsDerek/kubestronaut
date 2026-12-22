# shellcheck shell=bash
d="$ROOT/work/ckad-18"
# metrics-server needs up to a minute to report a new Pod; retry until it does.
retry 120 kubectl -n ckad-18 top pod -l app=cache >/dev/null 2>&1
# kubectl top sorts the biggest first with --sort-by; print only the NAME column.
kubectl -n ckad-18 top pods --sort-by=memory --no-headers | awk 'NR == 1 {print $1}' >"$d/top-memory.txt"
# get --sort-by sorts smallest first, so the most restarts is the last line.
kubectl -n ckad-18 get pods --sort-by='.status.containerStatuses[0].restartCount' \
  -o custom-columns=NAME:.metadata.name --no-headers | tail -n 1 >"$d/most-restarts.txt"
# Which command shows the crash depends on the moment. Once the container runs again, --previous shows the run
# that crashed. While the Pod waits in CrashLoopBackOff, plain kubectl logs shows that last crash, and --previous
# may only print "unable to retrieve container logs" (still exiting 0): the kubelet keeps one dead instance only.
# Every crash prints the same line, so read both and keep the first error line.
p=$(cat "$d/most-restarts.txt")
{ kubectl -n ckad-18 logs "$p" --previous; kubectl -n ckad-18 logs "$p"; } 2>/dev/null | awk '/^error/ && !n++' >"$d/error.txt"
