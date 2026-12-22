# shellcheck shell=bash
new_ns ckne-20
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: probe, namespace: ckne-20 }
spec:
  nodeName: kubestronaut-worker
  terminationGracePeriodSeconds: 1
  containers: [{ name: c, image: "busybox:1.37", command: [sleep, "3600"] }]
YAML
kubectl -n ckne-20 wait --for=condition=Ready pod/probe --timeout=120s
