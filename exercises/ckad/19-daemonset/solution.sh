# shellcheck shell=bash
# kubectl create deployment --dry-run=client -o yaml gives a skeleton: change the kind to DaemonSet and remove
# replicas and strategy. The toleration lets it run on control plane nodes, which are tainted NoSchedule.
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: DaemonSet
metadata: { name: log-agent, namespace: ckad-19 }
spec:
  selector: { matchLabels: { app: log-agent } }
  template:
    metadata: { labels: { app: log-agent } }
    spec:
      tolerations:
        - { key: node-role.kubernetes.io/control-plane, operator: Exists, effect: NoSchedule }
      containers:
        - name: agent
          image: busybox:1.37
          command: [sh, -c, 'while true; do ls /host/var/log/containers | wc -l; sleep 30; done']
          resources: { requests: { cpu: 10m, memory: 16Mi } }
          volumeMounts: [{ name: varlog, mountPath: /host/var/log, readOnly: true }]
      volumes:
        - { name: varlog, hostPath: { path: /var/log } }
YAML
kubectl -n ckad-19 rollout status ds/log-agent --timeout=120s
