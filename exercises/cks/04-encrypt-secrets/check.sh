# shellcheck shell=bash
raw() {
  kubectl -n kube-system exec "etcd-$CP_NODE" -- etcdctl --endpoints=https://127.0.0.1:2379 \
    --cacert=/etc/kubernetes/pki/etcd/ca.crt --cert=/etc/kubernetes/pki/etcd/server.crt \
    --key=/etc/kubernetes/pki/etcd/server.key get "/registry/secrets/cks-04/$1" --print-value-only | tr -d '\0'
}
encrypted() { [[ $(raw "$1") == k8s:enc:* ]]; }
ok "API server is healthy" kubectl get --raw /readyz
ok "existing Secret is encrypted in etcd" encrypted old
kubectl -n cks-04 delete secret new --ignore-not-found >/dev/null
kubectl -n cks-04 create secret generic new --from-literal=a=b >/dev/null
ok "new Secrets are encrypted in etcd" encrypted new
eq "Secret is still readable through the API" plaintext sh -c "kubectl -n cks-04 get secret old -o jsonpath='{.data.password}' | base64 -d"
finish
