# shellcheck shell=bash
if [[ -s "$STATE/Corefile.ckne02" ]]; then
  kubectl -n kube-system create cm coredns --from-file=Corefile="$STATE/Corefile.ckne02" --dry-run=client -o yaml | kubectl apply -f -
  kubectl -n kube-system rollout restart deploy/coredns
  kubectl -n kube-system rollout status deploy/coredns --timeout=120s
  rm "$STATE/Corefile.ckne02"
fi
