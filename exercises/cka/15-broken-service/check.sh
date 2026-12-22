# shellcheck shell=bash
eq "the Deployment was not changed" "api backend" kubectl -n cka-15 get deploy api -o jsonpath='{.spec.template.metadata.labels.app} {.spec.template.metadata.labels.tier}'
ok "the Service has 2 ready endpoints" test "$(kubectl -n cka-15 get endpointslices -l kubernetes.io/service-name=api -o json | jq '[.items[].endpoints[]? | select(.conditions.ready)] | length')" -eq 2
ok "client reaches api by name" sh -c "kubectl -n cka-15 exec client -- wget -qO- -T 3 http://api/hostname | grep -q ^api-"
finish
