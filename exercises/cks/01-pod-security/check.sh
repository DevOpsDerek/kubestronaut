# shellcheck shell=bash
eq "restricted is enforced" restricted kubectl get ns cks-01 -o jsonpath='{.metadata.labels.pod-security\.kubernetes\.io/enforce}'
ok "rollout finished" kubectl -n cks-01 rollout status deploy/web --timeout=30s
ok "pod template meets the standard" test -z "$(kubectl -n cks-01 get deploy web -o json | jq '{apiVersion:"v1",kind:"Pod",metadata:{name:"probe",namespace:"cks-01"},spec:.spec.template.spec}' | kubectl create --dry-run=server -f - 2>&1 >/dev/null)"
finish
