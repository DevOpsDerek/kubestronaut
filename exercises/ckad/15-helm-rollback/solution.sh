# shellcheck shell=bash
helm -n ckad-15 history shop
helm -n ckad-15 get values shop --revision 3
kubectl -n ckad-15 create configmap answer --from-literal=tag=2.99-hotfix
helm -n ckad-15 rollback shop 2 --wait
kubectl -n ckad-15 rollout status deploy/shop --timeout=120s
