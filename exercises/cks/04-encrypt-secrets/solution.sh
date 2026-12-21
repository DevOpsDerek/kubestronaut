# shellcheck shell=bash
on_node "$CP_NODE" mkdir -p /etc/kubernetes/enc
on_node "$CP_NODE" sh -c 'umask 077; cat >/etc/kubernetes/enc/enc.yaml' <<YAML
apiVersion: apiserver.config.k8s.io/v1
kind: EncryptionConfiguration
resources:
  - resources: [secrets]
    providers:
      - secretbox: { keys: [{ name: key1, secret: $(openssl rand -base64 32) }] }
      - identity: {} # still able to read what was stored before
YAML

# Edit the static Pod manifest. By hand you would use vi; back it up OUTSIDE the manifests directory.
# shellcheck disable=SC2016 # the variables are meant to expand on the node
on_node "$CP_NODE" sh -c '
  f=/etc/kubernetes/manifests/kube-apiserver.yaml
  sed -e "s|^    - kube-apiserver\$|&\n    - --encryption-provider-config=/etc/kubernetes/enc/enc.yaml|" \
    -e "s|^    volumeMounts:|&\n    - { name: enc, mountPath: /etc/kubernetes/enc, readOnly: true }|" -e "s|^  volumes:|&\n  - { name: enc, hostPath: { path: /etc/kubernetes/enc, type: DirectoryOrCreate } }|" $f >/tmp/api.yaml && cp /tmp/api.yaml $f'
wait_api

# Existing Secrets are only encrypted when they are written again.
kubectl -n cks-04 get secret old -o json | kubectl replace -f -
