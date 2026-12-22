# shellcheck shell=bash
kubectl -n cka-15 get endpointslices -l kubernetes.io/service-name=api   # no endpoints: the selector is wrong
kubectl -n cka-15 get pods --show-labels
kubectl -n cka-15 patch svc api --type=json -p '[{"op":"replace","path":"/spec/selector/tier","value":"backend"},{"op":"replace","path":"/spec/ports/0/targetPort","value":8080}]'
retry 30 sh -c "kubectl -n cka-15 exec client -- wget -qO- -T 3 http://api/hostname"
