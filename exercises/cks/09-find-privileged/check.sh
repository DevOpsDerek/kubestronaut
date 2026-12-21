# shellcheck shell=bash
r() { kubectl -n cks-09 get deploy "$1" -o jsonpath='{.spec.replicas}'; }
eq "privileged workload is stopped" 0 r metrics
eq "host-mounting workload is stopped" 0 r backup
eq "compliant workloads still run" "1 1" kubectl -n cks-09 get deploy frontend cache -o jsonpath='{.items[0].spec.replicas} {.items[1].spec.replicas}'
finish
