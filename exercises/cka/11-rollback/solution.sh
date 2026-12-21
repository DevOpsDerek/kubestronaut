# shellcheck shell=bash
kubectl -n cka-11 rollout history deploy/shop
kubectl -n cka-11 rollout undo deploy/shop
kubectl -n cka-11 patch deploy shop -p '{"spec":{"strategy":{"rollingUpdate":{"maxUnavailable":0,"maxSurge":1}}}}'
kubectl -n cka-11 rollout status deploy/shop --timeout=120s
