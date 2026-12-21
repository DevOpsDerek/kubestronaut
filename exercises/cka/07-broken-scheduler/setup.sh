# shellcheck shell=bash
new_ns cka-07
on_node "$CP_NODE" sh -c 'cp -n /etc/kubernetes/manifests/kube-scheduler.yaml /etc/kubernetes/kube-scheduler.yaml.lab; sed -i "s|--kubeconfig=/etc/kubernetes/scheduler.conf|--kubeconfig=/etc/kubernetes/schedular.conf|" /etc/kubernetes/manifests/kube-scheduler.yaml'
gone() { ! on_node "$CP_NODE" pgrep -x kube-scheduler >/dev/null; }
sleep 5
retry 60 gone
kubectl apply -f - <<'YAML'
apiVersion: v1
kind: Pod
metadata: { name: stuck, namespace: cka-07 }
spec: { containers: [{ name: c, image: "registry.k8s.io/pause:3.10" }] }
YAML
