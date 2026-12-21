# 2. Default deny, and what it breaks

Exam domain: Kubernetes Security Fundamentals (network policy), Threat Model (lateral movement).

Both clusters in this lab run Cilium, which enforces NetworkPolicies.

```bash
kubectl create namespace walk
kubectl -n walk create deployment web --image=nginx:1.27
kubectl -n walk expose deployment web --port=80
kubectl -n walk rollout status deployment/web
kubectl -n walk run client --image=busybox:1.37 -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/client --timeout=2m
kubectl -n walk exec client -- wget -qO- -T 3 http://web | head -n 1      # works: no policy yet
```

Deny all ingress and egress in the namespace:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: default-deny }
spec:
  podSelector: {}
  policyTypes: [Ingress, Egress]
YAML
kubectl -n walk exec client -- wget -qO- -T 3 http://web          # fails
kubectl -n walk exec client -- nslookup web                       # DNS fails too
```

Allow DNS, then allow the client to reach web only:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: allow-dns }
spec:
  podSelector: {}
  policyTypes: [Egress]
  egress:
  - to: [{ namespaceSelector: { matchLabels: { kubernetes.io/metadata.name: kube-system } }, podSelector: { matchLabels: { k8s-app: kube-dns } } }]
    ports: [{ port: 53, protocol: UDP }, { port: 53, protocol: TCP }]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: client-to-web }
spec:
  podSelector: { matchLabels: { run: client } }
  policyTypes: [Egress]
  egress: [{ to: [{ podSelector: { matchLabels: { app: web } } }], ports: [{ port: 80 }] }]
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: web-from-client }
spec:
  podSelector: { matchLabels: { app: web } }
  policyTypes: [Ingress]
  ingress: [{ from: [{ podSelector: { matchLabels: { run: client } } }], ports: [{ port: 80 }] }]
YAML
kubectl -n walk exec client -- wget -qO- -T 3 http://web | head -n 1      # works again
kubectl -n walk exec client -- wget -qO- -T 3 http://example.com          # still blocked
```

Note that the namespace selector and Pod selector in `allow-dns` are in the **same** item, so both must match.

Check yourself:

1. Why did both an egress rule on the client and an ingress rule on web have to exist?
2. What would happen if the namespace and Pod selectors were two separate list items?
3. Which egress rule would block the cloud metadata endpoint but allow the rest of the internet?

Clean up: `kubectl delete namespace walk`
