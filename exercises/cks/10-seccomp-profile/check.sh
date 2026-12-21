# shellcheck shell=bash
profile() {
  kubectl -n cks-10 get pod app -o json |
    jq -r '(.spec.containers[0].securityContext.seccompProfile // .spec.securityContext.seccompProfile // {}) | "\(.type) \(.localhostProfile)"'
}
ok "profile file exists on the node" on_node "$WORKER_NODE" test -s /var/lib/kubelet/seccomp/profiles/no-mkdir.json
ok "profile is valid JSON" sh -c "docker exec $WORKER_NODE cat /var/lib/kubelet/seccomp/profiles/no-mkdir.json | jq -e .defaultAction"
eq "Pod uses the profile" "Localhost profiles/no-mkdir.json" profile
eq "Pod still runs on $WORKER_NODE" "$WORKER_NODE" kubectl -n cks-10 get pod app -o jsonpath='{.spec.nodeName}'
ok "Pod is running" kubectl -n cks-10 wait --for=condition=Ready pod/app --timeout=10s
ok "files can be created in /tmp" kubectl -n cks-10 exec app -- touch /tmp/file
no "folders cannot be created" kubectl -n cks-10 exec app -- mkdir /tmp/folder
finish
