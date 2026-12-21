# shellcheck shell=bash
eps() { kubectl -n ckad-08 get endpointslices -l kubernetes.io/service-name=web -o jsonpath='{.items[*].endpoints[*].targetRef.name}'; }
eq "green has 2 ready replicas" 2 kubectl -n ckad-08 get deploy web-green -o jsonpath='{.status.readyReplicas}'
eq "blue still runs" 2 kubectl -n ckad-08 get deploy web-blue -o jsonpath='{.status.readyReplicas}'
ok "Service reaches green" grep -q web-green <<<"$(eps)"
no "Service no longer reaches blue" grep -q web-blue <<<"$(eps)"
ok "Service answers" kubectl get --raw /api/v1/namespaces/ckad-08/services/web:80/proxy/hostname
finish
