# shellcheck shell=bash
kubectl delete runtimeclass sandboxed --ignore-not-found >/dev/null
kubectl label nodes --all sandbox- >/dev/null 2>&1 || true
