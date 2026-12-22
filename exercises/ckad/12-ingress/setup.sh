# shellcheck shell=bash
new_ns ckad-12
for app in shop api; do
  kubectl -n ckad-12 create deployment "$app" --image=traefik/whoami:v1.11 -- /whoami --port=8080
done
kubectl -n ckad-12 wait --for=condition=Available deploy --all --timeout=120s
