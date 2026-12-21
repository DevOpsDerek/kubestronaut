# shellcheck shell=bash
new_ns cks-10
on_node "$WORKER_NODE" mkdir -p /root/cks-10
on_node "$WORKER_NODE" tee /root/cks-10/app.yaml >/dev/null <<YAML
apiVersion: v1
kind: Pod
metadata: { name: app, namespace: cks-10 }
spec:
  nodeName: $WORKER_NODE
  terminationGracePeriodSeconds: 1
  containers:
    - name: app
      image: busybox:1.37
      command: [sleep, "86400"]
YAML
on_node "$WORKER_NODE" cat /root/cks-10/app.yaml | kubectl apply -f - >/dev/null
kubectl -n cks-10 wait --for=condition=Ready pod/app --timeout=120s >/dev/null
