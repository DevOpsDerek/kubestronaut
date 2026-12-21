# shellcheck shell=bash
c() { kubectl -n ckad-04 get cronjob report -o jsonpath="$1"; }
eq "schedule" "*/15 * * * *" c '{.spec.schedule}'
eq "runs never overlap" Forbid c '{.spec.concurrencyPolicy}'
eq "retry limit" 2 c '{.spec.jobTemplate.spec.backoffLimit}'
eq "manual run succeeded" 1 kubectl -n ckad-04 get job report-now -o jsonpath='{.status.succeeded}'
eq "manual run came from the CronJob" report kubectl -n ckad-04 get job report-now -o jsonpath='{.metadata.ownerReferences[0].name}'
finish
