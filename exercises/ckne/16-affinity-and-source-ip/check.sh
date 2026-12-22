# shellcheck shell=bash
eq "web: ClientIP affinity for 600 seconds" "ClientIP 600" kubectl -n ckne-16 get svc web -o jsonpath='{.spec.sessionAffinity} {.spec.sessionAffinityConfig.clientIP.timeoutSeconds}'
eq "edge: externalTrafficPolicy Local on port 30816" "Local 30816" kubectl -n ckne-16 get svc edge -o jsonpath='{.spec.externalTrafficPolicy} {.spec.ports[0].nodePort}'
eq "edge is still a NodePort Service" NodePort kubectl -n ckne-16 get svc edge -o jsonpath='{.spec.type}'
same() { [[ $(kubectl -n ckne-16 exec client -- sh -c 'for i in 1 2 3 4 5 6; do wget -qO- -T 2 http://web/hostname; echo; done' | sort -u | grep -c .) == 1 ]]; }
ok "six calls from client all reach the same Pod" retry 20 same
finish
