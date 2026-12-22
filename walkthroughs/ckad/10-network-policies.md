# 10. Network policies: default deny, AND versus OR, and DNS

Exam domain: Services and Networking (NetworkPolicies).

Without policies every Pod can reach every other Pod. As soon as a policy selects a Pod for a direction (ingress or
egress), only what some policy allows gets through in that direction. Set up a server, two clients here, and two more
in a second namespace:

```bash
kubectl create namespace walk
kubectl create namespace walk-ops
kubectl label namespace walk-ops team=ops
kubectl -n walk create deployment web --image=registry.k8s.io/e2e-test-images/agnhost:2.53 -- /agnhost netexec --http-port=8080
kubectl -n walk expose deployment web --port=80 --target-port=8080
kubectl -n walk run frontend --labels=role=frontend --image=busybox:1.37 -- sleep 3600
kubectl -n walk run other --labels=role=other --image=busybox:1.37 -- sleep 3600
kubectl -n walk-ops run monitor --labels=role=monitor --image=busybox:1.37 -- sleep 3600
kubectl -n walk-ops run stranger --labels=role=stranger --image=busybox:1.37 -- sleep 3600
kubectl -n walk rollout status deployment/web --timeout=2m
kubectl -n walk wait --for=condition=Ready pod --all --timeout=2m
kubectl -n walk-ops wait --for=condition=Ready pod --all --timeout=2m
cat > /tmp/walk-probe.sh <<'SH'
sleep 3                     # give a new policy a moment to reach every node
for c in walk/frontend walk/other walk-ops/monitor walk-ops/stranger; do
  printf '%-18s ' "$c"; kubectl -n "${c%/*}" exec "${c#*/}" -- wget -qO- -T 2 http://web.walk/hostname >/dev/null 2>&1 && echo allowed || echo blocked
done
SH
bash /tmp/walk-probe.sh                              # all allowed
```

**Default deny.** An empty `podSelector` selects every Pod in the namespace, and no `ingress` rules means nothing is
allowed in:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: default-deny-ingress }
spec:
  podSelector: {}
  policyTypes: [Ingress]
YAML
bash /tmp/walk-probe.sh                              # all blocked
```

Now allow the frontend. Policies only ever add permissions, and the port is the container's port, not the Service's:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: web-from-frontend }
spec:
  podSelector: { matchLabels: { app: web } }
  ingress:
  - from: [{ podSelector: { matchLabels: { role: frontend } } }]
    ports: [{ port: 8080 }]
YAML
bash /tmp/walk-probe.sh                              # frontend only
```

**AND versus OR.** You want the monitoring Pods of the ops team in. Read these two carefully. They differ by one dash:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: web-from-monitoring }
spec:
  podSelector: { matchLabels: { app: web } }
  ingress:
  - from:
    - namespaceSelector: { matchLabels: { team: ops } }
      podSelector: { matchLabels: { role: monitor } }
YAML
bash /tmp/walk-probe.sh                              # frontend and monitor
```

One list item with both selectors means **both** must match: Pods labelled `role=monitor` in namespaces labelled
`team=ops`. The stranger, in the right namespace with the wrong label, stays out. Now the version with a dash before
`podSelector`, which makes it a second list item:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: web-from-monitoring }
spec:
  podSelector: { matchLabels: { app: web } }
  ingress:
  - from:
    - namespaceSelector: { matchLabels: { team: ops } }
    - podSelector: { matchLabels: { role: monitor } }
YAML
bash /tmp/walk-probe.sh                              # the stranger gets in too
```

Two items mean **either** may match: anything in an ops namespace, or a `role=monitor` Pod in this namespace. That
is the mistake exam tasks are built around.

**Egress and DNS.** Lock down what the frontend may call. Once egress is restricted, DNS counts too, and forgetting it
breaks every name lookup:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata: { name: frontend-egress }
spec:
  podSelector: { matchLabels: { role: frontend } }
  policyTypes: [Egress]
  egress:
  - to: [{ podSelector: { matchLabels: { app: web } } }]
    ports: [{ port: 8080 }]
YAML
sleep 3
kubectl -n walk exec frontend -- wget -qO- -T 2 http://web/hostname || true     # bad address: DNS is blocked
kubectl -n walk patch networkpolicy frontend-egress --type=json -p '[{"op":"add","path":"/spec/egress/-","value":{"to":[{"namespaceSelector":{"matchLabels":{"kubernetes.io/metadata.name":"kube-system"}},"podSelector":{"matchLabels":{"k8s-app":"kube-dns"}}}],"ports":[{"port":53,"protocol":"UDP"},{"port":53,"protocol":"TCP"}]}}]'
sleep 3
kubectl -n walk exec frontend -- wget -qO- -T 2 http://web/hostname; echo
```

Every namespace carries the label `kubernetes.io/metadata.name`, which is the easiest way to select one namespace by
name.

Check yourself:

1. What does a policy with `podSelector: {}` and `policyTypes: [Ingress]` and no rules do?
2. Under `from:`, what is the difference between one item with a `namespaceSelector` and a `podSelector`, and two
   items with one each?
3. You allowed egress to a database, and now the app cannot find the database by name. What is missing?
4. A Service listens on 80 and its Pods on 8080. Which port goes in the policy?

Then practise: `./lab begin ckad-14` (restrict an app's traffic) and `cks-02` (default-deny networking).

Clean up:

```bash
kubectl delete namespace walk walk-ops
rm -f /tmp/walk-probe.sh
```
