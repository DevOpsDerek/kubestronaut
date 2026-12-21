# shellcheck shell=bash
# Drop the encrypted Secrets first: without the key they could not be read again.
if on_node "$CP_NODE" test -f /etc/kubernetes/kube-apiserver.yaml.cks04; then
  if on_node "$CP_NODE" grep -q encryption-provider-config /etc/kubernetes/manifests/kube-apiserver.yaml &&
    on_node "$CP_NODE" test -f /etc/kubernetes/enc/enc.yaml; then
    # Put 'identity' first so that writes are plain again, then rewrite every Secret in the cluster.
    on_node "$CP_NODE" sh -c 'sed -i -e "/- identity: {}/d" -e "s|^    providers:|&\n      - identity: {}|" /etc/kubernetes/enc/enc.yaml; mv /etc/kubernetes/manifests/kube-apiserver.yaml /tmp/api.yaml; sleep 5; mv /tmp/api.yaml /etc/kubernetes/manifests/kube-apiserver.yaml'
    # If the API server cannot start with the current manifest, only this exercise's Secrets are affected
    # unless you encrypted others too; in that case recreate the cluster.
    if wait_api; then kubectl get secrets -A -o json | kubectl replace -f - >/dev/null; fi
  fi
  on_node "$CP_NODE" mv /etc/kubernetes/kube-apiserver.yaml.cks04 /etc/kubernetes/manifests/kube-apiserver.yaml
  wait_api
  # Remove leftovers that could no longer be decrypted and would block deleting the namespace.
  kubectl -n kube-system exec "etcd-$CP_NODE" -- etcdctl --endpoints=https://127.0.0.1:2379 \
    --cacert=/etc/kubernetes/pki/etcd/ca.crt --cert=/etc/kubernetes/pki/etcd/server.crt \
    --key=/etc/kubernetes/pki/etcd/server.key del --prefix /registry/secrets/cks-04/ >/dev/null
fi
on_node "$CP_NODE" rm -rf /etc/kubernetes/enc
