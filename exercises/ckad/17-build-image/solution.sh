# shellcheck shell=bash
d="$ROOT/work/ckad-17"
# The last line is an empty ENTRYPOINT, and CMD names the wrong file.
sed -i.bak '/^ENTRYPOINT$/d; s|CMD \["/app/greet"\]|CMD ["/app/greet.sh"]|' "$d/Dockerfile"
docker build -t lab/greeter:v1 "$d"
kind load docker-image lab/greeter:v1 --name kubestronaut
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata: { name: greeter, namespace: ckad-17 }
spec:
  replicas: 1
  selector: { matchLabels: { app: greeter } }
  template:
    metadata: { labels: { app: greeter } }
    spec:
      terminationGracePeriodSeconds: 1
      containers:
        - name: greeter
          image: lab/greeter:v1
          imagePullPolicy: Never
YAML
kubectl -n ckad-17 rollout status deploy/greeter --timeout=120s
