# shellcheck shell=bash
mkdir -p "$ROOT/work/ckad-06/overlays/prod"
cat >"$ROOT/work/ckad-06/overlays/prod/kustomization.yaml" <<'YAML'
resources: [../../base]
namespace: ckad-06
namePrefix: prod-
replicas: [{ name: web, count: 3 }]
labels: [{ pairs: { env: prod } }]
YAML
kubectl apply -k "$ROOT/work/ckad-06/overlays/prod"
kubectl -n ckad-06 rollout status deploy/prod-web --timeout=120s
