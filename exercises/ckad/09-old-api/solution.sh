# shellcheck shell=bash
f="$ROOT/work/ckad-09/app.yaml"
sed -i.bak -e 's|batch/v1beta1|batch/v1|' -e 's|networking.k8s.io/v1beta1|networking.k8s.io/v1|' \
  -e 's|backend: .*|pathType: Prefix\n            backend: { service: { name: web, port: { number: 80 } } }|' "$f"
kubectl apply -f "$f"
