# shellcheck shell=bash
eq "init container fetch and container server" "fetch server" kubectl -n ckad-11 get pod web -o jsonpath='{.spec.initContainers[0].name} {.spec.containers[0].name}'
eq "content is an emptyDir" "content" kubectl -n ckad-11 get pod web -o jsonpath='{.spec.volumes[?(@.emptyDir)].name}'
eq "mounted at /work and /www" "/work /www" kubectl -n ckad-11 get pod web -o jsonpath='{.spec.initContainers[0].volumeMounts[?(@.name=="content")].mountPath} {.spec.containers[0].volumeMounts[?(@.name=="content")].mountPath}'
eq "the page is served" "hello from init" kubectl -n ckad-11 exec web -c server -- wget -qO- localhost:8080
finish
