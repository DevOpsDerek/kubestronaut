# shellcheck shell=bash
p() { kubectl -n cks-08 get netpol no-metadata -o json; }
ok "it selects every pod" jq -e '.spec.podSelector|length==0' <<<"$(p)"
ok "it covers egress only" jq -e '.spec.policyTypes==["Egress"]' <<<"$(p)"
ok "only that address is excluded" jq -e '[.spec.egress[].to[]?.ipBlock|select(.)|.except]==[["169.254.169.254/32"]]' <<<"$(p)"
ok "other traffic still works by name" kubectl -n cks-08 exec client -- /agnhost connect api:80 --timeout=4s
finish
