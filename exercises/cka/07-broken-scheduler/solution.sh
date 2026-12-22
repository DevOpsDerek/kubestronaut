# shellcheck shell=bash
# kubectl -n kube-system get pods            -> kube-scheduler in CrashLoopBackOff
# kubectl -n kube-system logs kube-scheduler-... -> schedular.conf: no such file
on_node "$CP_NODE" sed -i 's|schedular.conf|scheduler.conf|' /etc/kubernetes/manifests/kube-scheduler.yaml
kubectl -n cka-07 wait --for=condition=Ready pod/stuck --timeout=180s
# After you edit a static Pod manifest, kubectl get pods can show the old Ready status for a few seconds,
# then "0/1" while the new container passes its startup probe. The process answers sooner, on the node:
#   curl -k https://127.0.0.1:10259/readyz      (the controller manager: /healthz on port 10257)
healthy() { [[ $(on_node "$CP_NODE" curl -sk --max-time 5 https://127.0.0.1:10259/readyz) == ok ]]; }
retry 120 healthy
