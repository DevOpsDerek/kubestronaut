# shellcheck shell=bash
f="$ROOT/work/cka-13/widgets.yaml"
kubectl apply -f "$f" || true # metadata.name: must be spec.names.plural+"."+spec.group
sed -i.bak 's/name: widget.lab.example.com/name: widgets.lab.example.com/' "$f"
kubectl apply -f "$f"
kubectl wait --for=condition=Established crd/widgets.lab.example.com --timeout=60s
kubectl apply -f - <<'YAML'
apiVersion: lab.example.com/v1
kind: Widget
metadata: { name: blue, namespace: cka-13 }
spec: { size: 3, colour: blue }
YAML
kubectl api-resources --api-group=lab.example.com
kubectl -n cka-13 create configmap answer --from-literal=short=gdg
