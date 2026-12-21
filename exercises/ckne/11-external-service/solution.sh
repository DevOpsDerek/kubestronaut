# shellcheck shell=bash
kubectl apply -f - <<YAML
apiVersion: v1
kind: Service
metadata: { name: external-db, namespace: ckne-11 }
spec:
  ports: [{ port: 80, targetPort: 8080 }]
---
apiVersion: discovery.k8s.io/v1
kind: EndpointSlice
metadata:
  name: external-db-1
  namespace: ckne-11
  labels: { kubernetes.io/service-name: external-db } # this label is what links it to the Service
addressType: IPv4
ports: [{ port: 8080 }] # the target port; the name must match the Service port's name (here, none)
endpoints:
  - addresses: ["$(kubectl -n ckne-11 get cm external -o jsonpath='{.data.ip}')"]
YAML
sleep 3
