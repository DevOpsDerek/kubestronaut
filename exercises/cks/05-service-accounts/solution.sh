# shellcheck shell=bash
kubectl delete clusterrolebinding cks-05-oops
kubectl -n cks-05 create serviceaccount worker
kubectl -n cks-05 create role worker --verb=get,list --resource=configmaps
kubectl -n cks-05 create rolebinding worker --role=worker --serviceaccount=cks-05:worker
kubectl -n cks-05 patch deploy worker -p '{"spec":{"template":{"spec":{"serviceAccountName":"worker","automountServiceAccountToken":false}}}}'
kubectl -n cks-05 rollout status deploy/worker --timeout=120s
