# shellcheck shell=bash
kubectl -n kube-system get cm coredns -o json |
  jq '.data.Corefile |= sub("ready\n"; "ready\n    rewrite name db.corp.internal db.ckne-02.svc.cluster.local\n")' |
  kubectl apply -f -
kubectl -n kube-system rollout restart deploy/coredns # or wait for the 'reload' plugin
kubectl -n kube-system rollout status deploy/coredns --timeout=120s
sleep 5
