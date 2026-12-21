# shellcheck shell=bash
ok "Service exists" kubectl -n ckne-11 get svc external-db
eq "it has no selector" "" kubectl -n ckne-11 get svc external-db -o jsonpath='{.spec.selector}'
eq "EndpointSlice points at the address" "$(kubectl -n ckne-11 get cm external -o jsonpath='{.data.ip}')" \
  kubectl -n ckne-11 get endpointslices -l kubernetes.io/service-name=external-db -o jsonpath='{.items[*].endpoints[*].addresses[*]}'
eq "it answers by name" not-managed kubectl -n ckne-11 exec client -- curl -s -m 4 http://external-db/hostname
finish
