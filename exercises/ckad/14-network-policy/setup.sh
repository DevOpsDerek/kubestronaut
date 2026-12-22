# shellcheck shell=bash
new_ns ckad-14
for p in frontend:web api:api db:db other:web; do
  name=${p%%:*} role=${p##*:} port=8080
  [[ $name == db ]] && port=5432
  kubectl -n ckad-14 run "$name" --labels="app=$name,role=$role" --port=$port --expose=true \
    --image=registry.k8s.io/e2e-test-images/agnhost:2.53 -- netexec --http-port=$port >/dev/null
done
kubectl -n ckad-14 wait --for=condition=Ready pod --all --timeout=120s
