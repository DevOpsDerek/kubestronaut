# shellcheck shell=bash
new_ns cks-09
mk() {
  kubectl apply -f - <<YAML
apiVersion: apps/v1
kind: Deployment
metadata: { name: $1, namespace: cks-09 }
spec:
  selector: { matchLabels: { app: $1 } }
  template:
    metadata: { labels: { app: $1 } }
    spec:
      terminationGracePeriodSeconds: 1
      volumes: [{ name: v, $2 }]
      containers:
        - { name: main, image: "registry.k8s.io/pause:3.10", volumeMounts: [{ name: v, mountPath: /data }] }
        - { name: helper, image: "registry.k8s.io/pause:3.10", securityContext: { $3 } }
YAML
}
mk frontend "emptyDir: {}" "privileged: false"
mk metrics "emptyDir: {}" "privileged: true"
mk backup "hostPath: { path: /etc }" "privileged: false"
mk cache "emptyDir: {}" "runAsUser: 1000"
kubectl -n cks-09 wait --for=condition=Available deploy --all --timeout=120s
