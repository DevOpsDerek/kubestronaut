# shellcheck shell=bash
eq "the working image is back" registry.k8s.io/e2e-test-images/agnhost:2.53 kubectl -n cka-11 get deploy shop -o jsonpath='{.spec.template.spec.containers[0].image}'
eq "no replica may be unavailable, 1 extra" "0 1" kubectl -n cka-11 get deploy shop -o jsonpath='{.spec.strategy.rollingUpdate.maxUnavailable} {.spec.strategy.rollingUpdate.maxSurge}'
eq "all replicas run the current revision" "3 3" kubectl -n cka-11 get deploy shop -o jsonpath='{.status.updatedReplicas} {.status.readyReplicas}'
finish
