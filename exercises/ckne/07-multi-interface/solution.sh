# shellcheck shell=bash
kubectl apply -f - <<'YAML'
apiVersion: k8s.cni.cncf.io/v1
kind: NetworkAttachmentDefinition
metadata: { name: storage-net, namespace: ckne-07 }
spec:
  config: |
    {
      "cniVersion": "0.3.1",
      "type": "bridge",
      "bridge": "br-storage",
      "ipam": { "type": "host-local", "subnet": "192.168.50.0/24" }
    }
YAML
for p in a b; do
  kubectl -n ckne-07 apply -f - <<YAML
apiVersion: v1
kind: Pod
metadata: { name: $p, annotations: { k8s.v1.cni.cncf.io/networks: storage-net } }
spec:
  nodeName: kubestronaut-worker
  terminationGracePeriodSeconds: 1
  containers: [{ name: c, image: "busybox:1.37", command: [sleep, infinity] }]
YAML
done
kubectl -n ckne-07 wait --for=condition=Ready pod/a pod/b --timeout=120s
