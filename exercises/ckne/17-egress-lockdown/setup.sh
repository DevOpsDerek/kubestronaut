# shellcheck shell=bash
new_ns ckne-17
for p in app:8080 db:5432 cache:6379; do
  n=${p%%:*} port=${p##*:}
  kubectl -n ckne-17 run "$n" --labels="app=$n" --port="$port" --expose=true \
    --image=registry.k8s.io/e2e-test-images/agnhost:2.53 -- netexec --http-port="$port" >/dev/null
done
kubectl -n ckne-17 wait --for=condition=Ready pod --all --timeout=120s
