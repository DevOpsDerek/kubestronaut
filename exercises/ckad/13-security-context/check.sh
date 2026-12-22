# shellcheck shell=bash
j() { kubectl -n ckad-13 get deploy app -o jsonpath="$1"; }
eq "Pod runs as 1000:3000 with fsGroup 2000" "1000 3000 2000" j '{.spec.template.spec.securityContext.runAsUser} {.spec.template.spec.securityContext.runAsGroup} {.spec.template.spec.securityContext.fsGroup}'
eq "no privilege escalation, read-only root" "false true" j '{.spec.template.spec.containers[0].securityContext.allowPrivilegeEscalation} {.spec.template.spec.containers[0].securityContext.readOnlyRootFilesystem}'
eq "drops ALL, adds NET_BIND_SERVICE" '["ALL"] ["NET_BIND_SERVICE"]' j '{.spec.template.spec.containers[0].securityContext.capabilities.drop} {.spec.template.spec.containers[0].securityContext.capabilities.add}'
eq "an emptyDir is mounted at /tmp" /tmp sh -c "kubectl -n ckad-13 get deploy app -o json | jq -r '.spec.template.spec as \$s | \$s.containers[0].volumeMounts[] | select(.name as \$n | \$s.volumes[] | select(.name == \$n and .emptyDir)) | .mountPath'"
eq "all replicas updated and ready" "2 2" j '{.status.updatedReplicas} {.status.readyReplicas}'
eq "the process runs as 1000:3000" "uid=1000 gid=3000" sh -c "kubectl -n ckad-13 exec deploy/app -- id | cut -d' ' -f1,2 | sed 's/([^)]*)//g'"
ok "root file system is read-only" sh -c "! kubectl -n ckad-13 exec deploy/app -- touch /oops"
finish
