# shellcheck shell=bash
eq "the Deployment was not changed" "wait-for-queue MODE" kubectl -n cka-18 get deploy worker -o jsonpath='{.spec.template.spec.initContainers[0].name} {.spec.template.spec.containers[0].env[0].valueFrom.configMapKeyRef.key}'
eq "worker has 2 ready replicas" 2 kubectl -n cka-18 get deploy worker -o jsonpath='{.status.readyReplicas}'
ok "the worker runs in fast mode" sh -c "kubectl -n cka-18 logs deploy/worker -c worker | grep -q 'running in fast mode'"
finish
