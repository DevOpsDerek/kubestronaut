# shellcheck shell=bash
kubectl get clusterrolebindings,rolebindings -A -o json |
  jq -r '.items[] | select(any(.subjects[]?; .name == "system:anonymous" or .name == "system:unauthenticated")) | "\(.kind) \(.metadata.namespace // "-") \(.metadata.name)"'
kubectl delete clusterrolebinding cks-13-monitoring
# public-read also serves developers, so remove only the anonymous subject (team-view would cover them too).
kubectl -n cks-13 patch rolebinding public-read --type=json -p '[{"op":"remove","path":"/subjects/1"}]'
