# shellcheck shell=bash
kubectl -n ckad-08 get deploy web-blue -o json | jq '
  del(.metadata.uid,.metadata.resourceVersion,.metadata.creationTimestamp,.metadata.annotations,.status)
  | .metadata.name="web-green" | .spec.selector.matchLabels.version="green"
  | .spec.template.metadata.labels.version="green"' | kubectl apply -f -
kubectl -n ckad-08 rollout status deploy/web-green --timeout=120s
kubectl -n ckad-08 set selector svc/web app=web,version=green
sleep 3
