# shellcheck shell=bash
new_ns ckne-11
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: not-managed, namespace: ckne-11 }
spec:
  terminationGracePeriodSeconds: 1
  containers: [{ name: c, image: "registry.k8s.io/e2e-test-images/agnhost:2.53", args: [netexec, --http-port=8080] }]
YAML
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: client, namespace: ckne-11, labels: { app: client } }
spec:
  terminationGracePeriodSeconds: 1
  containers: [{ name: c, image: "registry.k8s.io/e2e-test-images/agnhost:2.53", args: [pause] }]
YAML
kubectl -n ckne-11 wait --for=condition=Ready pod/client --timeout=120s
kubectl -n ckne-11 wait --for=condition=Ready pod/not-managed --timeout=120s
kubectl -n ckne-11 create configmap external --from-literal=ip="$(kubectl -n ckne-11 get pod not-managed -o jsonpath='{.status.podIP}')"
