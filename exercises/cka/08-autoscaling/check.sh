# shellcheck shell=bash
j() { kubectl -n cka-08 get hpa api -o jsonpath="$1"; }
eq "CPU request is 100m" 100m kubectl -n cka-08 get deploy api -o jsonpath='{.spec.template.spec.containers[0].resources.requests.cpu}'
eq "min and max replicas" "2 5" j '{.spec.minReplicas} {.spec.maxReplicas}'
eq "target is 50% CPU" "cpu 50" j '{.spec.metrics[0].resource.name} {.spec.metrics[0].resource.target.averageUtilization}'
eq "the HPA can read metrics" True j '{.status.conditions[?(@.type=="ScalingActive")].status}'
finish
