# shellcheck shell=bash
for p in $(kubectl -n cks-15 get pods -o name); do
  if kubectl -n cks-15 exec "$p" -- ps -o comm | grep -qx xmrig; then
    owner=$(kubectl -n cks-15 get "$p" -o jsonpath='{.metadata.labels.app}'); echo "$p runs xmrig ($owner)"
  fi
done
# On a node instead: ps -eo pid,comm | grep xmrig; then nsenter or crictl inspect to map the PID to a container.
kubectl -n cks-15 create configmap answer --from-literal=deployment=reports
kubectl -n cks-15 scale deploy reports --replicas=0
