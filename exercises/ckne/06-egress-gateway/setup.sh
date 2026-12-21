# shellcheck shell=bash
new_ns ckne-06
docker rm -f kubestronaut-external >/dev/null 2>&1 || true
docker run -d --name kubestronaut-external --network kind registry.k8s.io/e2e-test-images/agnhost:2.53 netexec --http-port=8080 >/dev/null
kubectl -n ckne-06 create configmap external \
  --from-literal=ip="$(docker inspect -f '{{.NetworkSettings.Networks.kind.IPAddress}}' kubestronaut-external)"
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: client, namespace: ckne-06, labels: { app: client } }
spec:
  nodeName: kubestronaut-worker
  terminationGracePeriodSeconds: 1
  containers: [{ name: c, image: "registry.k8s.io/e2e-test-images/agnhost:2.53", args: [pause] }]
YAML
kubectl -n ckne-06 wait --for=condition=Ready pod/client --timeout=120s
