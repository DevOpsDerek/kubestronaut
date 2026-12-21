# shellcheck shell=bash
# Running but 0/1 ready: the probe uses the wrong port, so the pods are kept out of the EndpointSlice.
kubectl -n ckne-01 patch deploy api --type=json \
  -p '[{"op":"replace","path":"/spec/template/spec/containers/0/readinessProbe/httpGet/port","value":8080}]'
# The Service targets a port name that no container declares.
kubectl -n ckne-01 patch svc api --type=json -p '[{"op":"replace","path":"/spec/ports/0/targetPort","value":"http"}]'
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: Service
metadata: { name: api-peers, namespace: ckne-01 }
spec:
  clusterIP: None
  publishNotReadyAddresses: true
  selector: { app: api }
  ports: [{ port: 8080 }]
YAML
kubectl -n ckne-01 rollout status deploy/api --timeout=120s
