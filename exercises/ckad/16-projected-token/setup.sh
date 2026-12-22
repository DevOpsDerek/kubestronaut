# shellcheck shell=bash
new_ns ckad-16
kubectl -n ckad-16 create configmap report --from-literal=day=monday
kubectl -n ckad-16 create deployment reporter --image=busybox:1.37 -- sleep 3600
kubectl -n ckad-16 wait --for=condition=Available deploy/reporter --timeout=120s
