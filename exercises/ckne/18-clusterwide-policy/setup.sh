# shellcheck shell=bash
for ns in ckne-18:dev ckne-18-stage:stage ckne-18-prod:prod; do
  n=${ns%%:*} env=${ns##*:}
  new_ns "$n"
  kubectl label ns "$n" env="$env" --overwrite >/dev/null
  kubectl -n "$n" run api --labels=app=api --port=8080 --expose=true \
    --image=registry.k8s.io/e2e-test-images/agnhost:2.53 -- netexec --http-port=8080 >/dev/null
  kubectl -n "$n" run client --labels=app=client --image=registry.k8s.io/e2e-test-images/agnhost:2.53 -- pause >/dev/null
done
for n in ckne-18 ckne-18-stage ckne-18-prod; do kubectl -n "$n" wait --for=condition=Ready pod --all --timeout=120s; done
