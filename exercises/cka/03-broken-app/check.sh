# shellcheck shell=bash
eq "2 replicas are ready" 2 kubectl -n cka-03 get deploy web -o jsonpath='{.status.readyReplicas}'
no "no pods are failing" grep -qE 'ImagePull|ErrImage|CreateContainer' <<<"$(kubectl -n cka-03 get pods --no-headers)"
ok "Service answers" kubectl get --raw /api/v1/namespaces/cka-03/services/web:80/proxy/hostname
finish
