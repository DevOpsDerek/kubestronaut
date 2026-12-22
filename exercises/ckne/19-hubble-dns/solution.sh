# shellcheck shell=bash
node=$(kubectl -n ckne-19 get pod app -o jsonpath='{.spec.nodeName}')
agent=$(kubectl -n kube-system get pods -l k8s-app=cilium --field-selector spec.nodeName="$node" -o name | head -1)
retry 60 sh -c "kubectl -n kube-system exec $agent -c cilium-agent -- hubble observe --namespace ckne-19 --protocol dns --last 200 -o compact | grep -q inventroy"
kubectl -n kube-system exec "$agent" -c cilium-agent -- hubble observe --namespace ckne-19 --protocol dns --last 20 -o compact | grep -m3 inventroy || true
kubectl -n ckne-19 create configmap answer --from-literal=name=inventroy
# Either a second Service with the same selector, or an ExternalName to the real Service.
kubectl -n ckne-19 create service clusterip inventroy --tcp=8080:8080 --dry-run=client -o yaml |
  sed 's/app: inventroy/app: inventory/' | kubectl apply -f -
