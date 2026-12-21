# shellcheck shell=bash
as() { kubectl auth can-i --as=system:serviceaccount:cka-01:deployer "$@"; }
ok "ServiceAccount exists" kubectl -n cka-01 get sa deployer
for v in get list create update; do ok "can $v deployments" as "$v" deployments.apps -n cka-01; done
no "cannot delete deployments" as delete deployments.apps -n cka-01
no "cannot read secrets" as get secrets -n cka-01
no "has no access in other namespaces" as list deployments.apps -n default
finish
