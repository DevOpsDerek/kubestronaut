# shellcheck shell=bash
new_ns ckne-21
for v in v1 v2; do
  kubectl -n ckne-21 create deployment "$v" --image=traefik/whoami:v1.11 -- /whoami --port=8080 >/dev/null
  kubectl -n ckne-21 expose deployment "$v" --port=80 --target-port=8080 >/dev/null
done
kubectl -n ckne-21 wait --for=condition=Available deploy --all --timeout=120s
