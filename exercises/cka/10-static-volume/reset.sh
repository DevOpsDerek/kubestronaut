# shellcheck shell=bash
kubectl delete pvc static -n cka-10 --ignore-not-found
kubectl delete pv cka-10-pv --ignore-not-found
