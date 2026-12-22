title: Investigate an incident in the audit log
domain: Monitoring, Logging and Runtime Security
minutes: 8
targets: local aks
namespace: cks-16
---
# Investigate an incident in the audit log

Secret `db-creds` in namespace `payments` was deleted last night. The API server's audit log for that period is
in `work/cks-16/audit.log` (one JSON event per line).

Find **who** deleted it and **from which IP address**. Only a request that succeeded counts. Save both:

    kubectl -n cks-16 create configmap answer --from-literal=user=<username> --from-literal=ip=<address>

Hint: `jq -c 'select(.verb == "delete" and .objectRef.resource == "secrets")' work/cks-16/audit.log`
