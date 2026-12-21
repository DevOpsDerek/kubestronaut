# shellcheck shell=bash
eq "3 replicas are ready" 3 kubectl -n ckad-06 get deploy prod-web -o jsonpath='{.status.readyReplicas}'
eq "label is set" prod kubectl -n ckad-06 get deploy prod-web -o jsonpath='{.metadata.labels.env}'
ok "overlay exists" kubectl kustomize "$ROOT/work/ckad-06/overlays/prod"
no "base is unchanged" grep -qE 'prod|replicas: 3' "$ROOT/work/ckad-06/base/web.yaml"
finish
