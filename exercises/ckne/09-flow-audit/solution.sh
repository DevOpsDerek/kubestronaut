# shellcheck shell=bash
dropped() {
  local agent
  for agent in $(kubectl -n kube-system get pods -l k8s-app=cilium -o name); do
    kubectl -n kube-system exec "$agent" -c cilium-agent -- \
      hubble observe --namespace ckne-09 --verdict DROPPED --last 50 -o json
  done | jq -r '.flow.source.pod_name // empty' | sort | uniq -c | sort -rn
}
sleep 8
dropped
kubectl -n ckne-09 create configmap answer --from-literal=pod="$(dropped | awk 'NR==1{print $2}')"
