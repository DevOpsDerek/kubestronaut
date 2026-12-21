# shellcheck shell=bash
eq "canary has 1 ready replica" 1 kubectl -n ckad-03 get deploy web-canary -o jsonpath='{.status.readyReplicas}'
eq "stable still has 4" 4 kubectl -n ckad-03 get deploy web -o jsonpath='{.status.readyReplicas}'
eq "canary selector includes the track" canary kubectl -n ckad-03 get deploy web-canary -o jsonpath='{.spec.selector.matchLabels.track}'
eq "Service has 5 endpoints" 5 sh -c "kubectl -n ckad-03 get endpointslices -l kubernetes.io/service-name=web -o jsonpath='{.items[*].endpoints[*].targetRef.name}' | wc -w | tr -d ' '"
ok "one endpoint is the canary" grep -q web-canary <<<"$(kubectl -n ckad-03 get endpointslices -l kubernetes.io/service-name=web -o jsonpath='{.items[*].endpoints[*].targetRef.name}')"
finish
