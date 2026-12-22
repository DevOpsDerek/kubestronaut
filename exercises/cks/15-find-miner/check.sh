# shellcheck shell=bash
eq "the right Deployment was named" reports kubectl -n cks-15 get cm answer -o jsonpath='{.data.deployment}'
eq "reports is scaled to 0" 0 kubectl -n cks-15 get deploy reports -o jsonpath='{.spec.replicas}'
for d in web cache sync; do
  eq "$d is still running" 1 kubectl -n cks-15 get deploy "$d" -o jsonpath='{.status.readyReplicas}'
done
finish
