# shellcheck shell=bash
# kubectl -n kube-system get pods            -> kube-scheduler in CrashLoopBackOff
# kubectl -n kube-system logs kube-scheduler-... -> schedular.conf: no such file
on_node "$CP_NODE" sed -i 's|schedular.conf|scheduler.conf|' /etc/kubernetes/manifests/kube-scheduler.yaml
kubectl -n cka-07 wait --for=condition=Ready pod/stuck --timeout=180s
kubectl -n kube-system wait --for=condition=Ready "pod/kube-scheduler-$CP_NODE" --timeout=120s
