# shellcheck shell=bash
kubectl -n ckne-15 get sts db -o jsonpath='{.spec.serviceName}{"\n"}'   # it expects a Service called db
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: Service
metadata: { name: db, namespace: ckne-15 }
spec:
  clusterIP: None
  selector: { app: db }
  ports: [{ name: pg, port: 5432 }]
YAML
retry 30 sh -c "kubectl -n ckne-15 exec client -- nslookup db-1.db.ckne-15.svc.cluster.local >/dev/null"
