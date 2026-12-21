# shellcheck shell=bash
kubectl delete ciliumegressgatewaypolicy ckne-06 --ignore-not-found
docker rm -f kubestronaut-external >/dev/null 2>&1 || true
