# shellcheck shell=bash
kubectl -n cks-09 get deploy -o json | jq -r '.items[]
  | select(any(.spec.template.spec.containers[]; .securityContext.privileged == true)
        or any(.spec.template.spec.volumes[]?; .hostPath != null)) | .metadata.name' |
  xargs kubectl -n cks-09 scale deploy --replicas=0
