# shellcheck shell=bash
jq -r 'select(.verb == "delete" and .objectRef.resource == "secrets" and .objectRef.namespace == "payments"
  and .objectRef.name == "db-creds") | "\(.responseStatus.code) \(.user.username) \(.sourceIPs[0])"' "$ROOT/work/cks-16/audit.log"
kubectl -n cks-16 create configmap answer --from-literal=user=sam@example.com --from-literal=ip=172.16.4.20
