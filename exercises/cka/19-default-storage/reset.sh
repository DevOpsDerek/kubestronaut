# shellcheck shell=bash
kubectl annotate sc standard storageclass.kubernetes.io/is-default-class=true --overwrite >/dev/null 2>&1 || true
kubectl delete namespace cka-19 --ignore-not-found --wait >/dev/null 2>&1 || true
# Retained volumes outlive their claims: remove the ones this exercise made.
for pv in $(kubectl get pv -o json | jq -r '.items[] | select(.spec.claimRef.namespace == "cka-19") | .metadata.name'); do
  kubectl delete pv "$pv" --wait=false
done
kubectl delete sc keep --ignore-not-found
