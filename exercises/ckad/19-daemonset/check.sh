# shellcheck shell=bash
nodes=$(kubectl get nodes --no-headers | wc -l | tr -d ' ')
eq "one ready Pod on each of the $nodes nodes" "$nodes $nodes" kubectl -n ckad-19 get ds log-agent -o jsonpath='{.status.desiredNumberScheduled} {.status.numberReady}'
eq "the Pods are labelled app=log-agent" "log-agent" kubectl -n ckad-19 get ds log-agent -o jsonpath='{.spec.template.metadata.labels.app}'
eq "requests 10m CPU and 16Mi memory" "10m 16Mi" kubectl -n ckad-19 get ds log-agent -o jsonpath='{.spec.template.spec.containers[0].resources.requests.cpu} {.spec.template.spec.containers[0].resources.requests.memory}'
ok "the agent can read the node's logs" kubectl -n ckad-19 exec ds/log-agent -- ls /host/var/log/containers
ok "the mount is read-only" kubectl -n ckad-19 exec ds/log-agent -- sh -c "grep ' /host/var/log ' /proc/mounts | grep -q ' ro,'"
finish
