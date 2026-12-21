# shellcheck shell=bash
x() { kubectl -n ckad-05 exec app -- "$@"; }
eq "LOG_LEVEL comes through" debug x printenv LOG_LEVEL
eq "it comes from the ConfigMap" app kubectl -n ckad-05 get pod app -o jsonpath='{.spec.containers[0].env[*].valueFrom.configMapKeyRef.name}{.spec.containers[0].envFrom[*].configMapRef.name}'
eq "Secret is mounted" s3cret x cat /etc/app/token
eq "runs as user 1000" 1000 x id -u
no "root filesystem is read-only" x touch /tmp/x
s() { kubectl -n ckad-05 get pod app -o jsonpath="{.spec.containers[0].securityContext$1}"; }
eq "no privilege escalation" false s .allowPrivilegeEscalation
eq "all capabilities dropped" '["ALL"]' s .capabilities.drop
eq "refuses root" true kubectl -n ckad-05 get pod app -o jsonpath='{.spec.securityContext.runAsNonRoot}{.spec.containers[0].securityContext.runAsNonRoot}'
finish
