# shellcheck shell=bash
new_ns ckne-19
name=$(printf inventroy | base64)
kubectl apply -f - <<YAML
apiVersion: apps/v1
kind: Deployment
metadata: { name: inventory, namespace: ckne-19 }
spec:
  replicas: 1
  selector: { matchLabels: { app: inventory } }
  template:
    metadata: { labels: { app: inventory } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: web
          image: registry.k8s.io/e2e-test-images/agnhost:2.53
          args: [netexec, --http-port=8080]
---
apiVersion: v1
kind: Service
metadata: { name: inventory, namespace: ckne-19 }
spec:
  selector: { app: inventory }
  ports: [{ port: 8080, targetPort: 8080 }]
---
apiVersion: v1
kind: Pod
metadata: { name: app, namespace: ckne-19, labels: { app: app } }
spec:
  terminationGracePeriodSeconds: 1
  containers:
    - name: app
      image: busybox:1.37
      env: [{ name: TARGET_B64, value: "$name" }]
      command: [sh, -c, 'n=\$(echo \$TARGET_B64 | base64 -d); while true; do if wget -qO- -T 2 http://\$n:8080/hostname >/dev/null 2>&1; then echo OK; else echo FAIL; fi; sleep 2; done']
---
# Lets Cilium's DNS proxy see the names app looks up, so Hubble can show them.
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata: { name: app-dns-visibility, namespace: ckne-19 }
spec:
  endpointSelector: { matchLabels: { app: app } }
  egress:
    - toEndpoints:
        - matchLabels: { k8s:io.kubernetes.pod.namespace: kube-system, k8s:k8s-app: kube-dns }
      toPorts:
        - ports: [{ port: "53", protocol: ANY }]
          rules: { dns: [{ matchPattern: "*" }] }
    - toEntities: [cluster]
YAML
kubectl -n ckne-19 wait --for=condition=Available deploy/inventory --timeout=120s
kubectl -n ckne-19 wait --for=condition=Ready pod/app --timeout=120s
