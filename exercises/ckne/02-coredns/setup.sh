# shellcheck shell=bash
new_ns ckne-02
kubectl -n kube-system get cm coredns -o jsonpath='{.data.Corefile}' >"$STATE/Corefile.ckne02"
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: Service
metadata: { name: db, namespace: ckne-02 }
spec:
  selector: { app: db }
  ports: [{ port: 80, targetPort: 8080 }]
YAML
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: client, namespace: ckne-02, labels: { app: client } }
spec:
  terminationGracePeriodSeconds: 1
  containers: [{ name: c, image: "registry.k8s.io/e2e-test-images/agnhost:2.53", args: [pause] }]
YAML
kubectl -n ckne-02 wait --for=condition=Ready pod/client --timeout=120s
