# shellcheck shell=bash
spec() { kubectl -n cks-14 get deploy billing -o json | jq -r ".spec.template.spec | $1"; }
eq "no Secret values in env or envFrom" 0 spec '[.containers[], (.initContainers // [])[] | (.env // [])[] | select(.valueFrom.secretKeyRef)] + [.containers[] | (.envFrom // [])[] | select(.secretRef)] | length'
eq "Secret db is a volume with mode 0400" "db 256" spec '.volumes[] | select(.secret) | "\(.secret.secretName) \(.secret.defaultMode)"'
eq "mounted read-only at /etc/db" "/etc/db true" spec '.containers[0].volumeMounts[] | select(.mountPath == "/etc/db") | "\(.mountPath) \(.readOnly)"'
eq "no token is mounted" false spec '.automountServiceAccountToken'
eq "all replicas updated and ready" "2 2" kubectl -n cks-14 get deploy billing -o jsonpath='{.status.updatedReplicas} {.status.readyReplicas}'
eq "the password file is readable by the app" s3cr3t-cks14 kubectl -n cks-14 exec deploy/billing -- cat /etc/db/password
eq "DB_PASSWORD is gone from the process" "" sh -c "kubectl -n cks-14 exec deploy/billing -- env | grep DB_PASSWORD"
finish
