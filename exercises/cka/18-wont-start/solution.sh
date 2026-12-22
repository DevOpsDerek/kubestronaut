# shellcheck shell=bash
kubectl -n cka-18 get pods                       # Init:0/1
kubectl -n cka-18 logs deploy/worker -c wait-for-queue --tail=3   # waiting for queue: there is no Service
kubectl -n cka-18 expose pod queue --port=5672
retry 90 sh -c "kubectl -n cka-18 get pods -l app=worker | grep -q CreateContainerConfigError"
kubectl -n cka-18 get pods                       # now CreateContainerConfigError
kubectl -n cka-18 describe pod -l app=worker | grep -m1 'find key' || true   # key MODE in ConfigMap settings
kubectl -n cka-18 patch configmap settings -p '{"data":{"MODE":"fast"}}'
kubectl -n cka-18 rollout status deploy/worker --timeout=120s
