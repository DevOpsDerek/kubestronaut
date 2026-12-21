# shellcheck shell=bash
eq "sidecar is native (init container that restarts)" Always kubectl -n ckad-01 get pod app -o jsonpath='{.spec.initContainers[?(@.name=="logger")].restartPolicy}'
ok "volume is an emptyDir" test -n "$(kubectl -n ckad-01 get pod app -o jsonpath='{.spec.volumes[?(@.emptyDir)].name}')"
eq "pod is ready" True kubectl -n ckad-01 get pod app -o jsonpath='{.status.conditions[?(@.type=="Ready")].status}'
ok "sidecar streams the log" test -n "$(kubectl -n ckad-01 logs app -c logger --tail=1)"
finish
