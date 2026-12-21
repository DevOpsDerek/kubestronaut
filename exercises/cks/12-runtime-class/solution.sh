# shellcheck shell=bash
node=$(kubectl get nodes -l '!node-role.kubernetes.io/control-plane' -o jsonpath='{.items[0].metadata.name}')
kubectl label node "$node" sandbox=true
kubectl apply -f - <<'YAML'
apiVersion: node.k8s.io/v1
kind: RuntimeClass
metadata: { name: sandboxed }
handler: runc
scheduling:
  nodeSelector: { sandbox: "true" }
YAML
# The RuntimeClass admission plugin copies scheduling.nodeSelector into each new Pod.
kubectl -n cks-12 patch deploy untrusted -p '{"spec":{"template":{"spec":{"runtimeClassName":"sandboxed"}}}}'
kubectl -n cks-12 rollout status deploy/untrusted --timeout=120s
