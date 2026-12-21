# shellcheck shell=bash
eq "both pods are ready" 2 kubectl -n ckne-01 get deploy api -o jsonpath='{.status.readyReplicas}'
ok "readiness probe is still there" test -n "$(kubectl -n ckne-01 get deploy api -o jsonpath='{.spec.template.spec.containers[0].readinessProbe.httpGet.path}')"
ok "Service answers" kubectl get --raw /api/v1/namespaces/ckne-01/services/api:80/proxy/hostname
eq "api-peers is headless" None kubectl -n ckne-01 get svc api-peers -o jsonpath='{.spec.clusterIP}'
eq "api-peers lists unready pods" true kubectl -n ckne-01 get svc api-peers -o jsonpath='{.spec.publishNotReadyAddresses}'
finish
