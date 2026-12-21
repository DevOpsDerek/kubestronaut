# 8. The cloud metadata endpoint

Exam domain: Threat Model (credential access), Overview (cloud layer).

Most useful on AKS, where a real metadata service answers at 169.254.169.254. On the local cluster the address does
not answer, but the policy works the same way.

```bash
kubectl create namespace walk
kubectl -n walk run probe --image=curlimages/curl:8.11.1 -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/probe --timeout=2m
kubectl -n walk exec probe -- curl -s -m 3 -H Metadata:true \
  'http://169.254.169.254/metadata/instance?api-version=2021-02-01' | head -c 300; echo
```

On AKS you will see the VM's details, such as its name and resource group. The same service can hand out tokens for
any identity assigned to the node, which is why attackers look for it.

Block it while allowing the rest of the internet:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: no-metadata }
spec:
  podSelector: {}
  policyTypes: [Egress]
  egress:
  - to: [{ ipBlock: { cidr: 0.0.0.0/0, except: [169.254.169.254/32] } }]
  - to: [{ namespaceSelector: { matchLabels: { kubernetes.io/metadata.name: kube-system } }, podSelector: { matchLabels: { k8s-app: kube-dns } } }]
    ports: [{ port: 53, protocol: UDP }, { port: 53, protocol: TCP }]
YAML
kubectl -n walk exec probe -- curl -s -m 3 -H Metadata:true \
  'http://169.254.169.254/metadata/instance?api-version=2021-02-01' || echo "blocked"
kubectl -n walk exec probe -- curl -sI -m 5 https://example.com | head -n 1
```

The second request works because of both rules. `0.0.0.0/0` allows the internet, but many CNIs, Cilium included, do
not apply `ipBlock` rules to Pods inside the cluster. So DNS to CoreDNS needs its own rule, selected by labels. Try
deleting the second rule and the request fails at the name lookup.

Check yourself:

1. What could an attacker do with a token from the metadata service?
2. Why is workload identity better than letting Pods use the node's identity?
3. Which layer of the 4Cs does this control belong to?

Clean up: `kubectl delete namespace walk`
