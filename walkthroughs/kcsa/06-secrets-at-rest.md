# 6. How Secrets are stored

Exam domain: Cluster Component Security (etcd, encryption at rest), Security Fundamentals (Secrets).

```bash
kubectl create namespace walk
kubectl -n walk create secret generic api --from-literal=key=s3cr3t-value
kubectl -n walk get secret api -o yaml | grep -A1 '^data'
```

Anyone who can `get` the Secret can decode it. Who can do that here?

```bash
kubectl auth can-i get secrets -n walk --as=system:serviceaccount:walk:default
kubectl get clusterroles -o name | while read -r r; do
  kubectl get "$r" -o json | grep -q '"secrets"' && echo "$r"; done | head -n 15
```

**Local cluster only:** look at the raw value in etcd. Without encryption at rest, the value is readable in the
database itself.

```bash
docker exec kubestronaut-control-plane sh -c '
  ETCDCTL_API=3 etcdctl --endpoints=https://127.0.0.1:2379 \
    --cacert=/etc/kubernetes/pki/etcd/ca.crt --cert=/etc/kubernetes/pki/etcd/server.crt \
    --key=/etc/kubernetes/pki/etcd/server.key get /registry/secrets/walk/api' | strings | grep s3cr3t
```

If `etcdctl` is not in the node image, read the same key from the etcd Pod:
`kubectl -n kube-system exec etcd-kubestronaut-control-plane -- etcdctl ...` with the same flags.

The CKS lab `cks-04` turns on encryption at rest; afterwards the same command shows a `k8s:enc:aescbc:v1:` prefix and
no readable value. On AKS you cannot reach etcd; Azure encrypts its storage, and you can add a KMS key.

Check yourself:

1. Encryption at rest is on. Can a user with `get secrets` still read the value?
2. Why must existing Secrets be rewritten after encryption is turned on?
3. Why is the `identity` provider dangerous as the first entry of an EncryptionConfiguration?

Clean up: `kubectl delete namespace walk`
