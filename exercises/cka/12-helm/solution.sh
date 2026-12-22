# shellcheck shell=bash
c="$ROOT/work/cka-12/webapp"
helm show values "$c"
helm install web "$c" -n cka-12 --set replicaCount=2 --set service.type=NodePort --wait
helm upgrade web "$c" -n cka-12 --reuse-values --set replicaCount=3 --wait
helm -n cka-12 uninstall old
helm -n cka-12 list
