# 8. Allow egress by DNS name, and watch the lookups

Exam domain: Network security and policy (egress control), Observability (DNS visibility).

A standard NetworkPolicy can only allow egress to IP ranges (`ipBlock`), and the addresses behind a name such as
`example.com` change. Cilium can allow egress by **name**: it watches the Pod's DNS answers and allows exactly the
addresses that the allowed names resolved to.

This walkthrough needs internet access from the cluster.

```bash
kubectl create namespace walk
kubectl -n walk run client --image=busybox:1.37 --labels=app=client -- sleep 3600
kubectl -n walk wait --for=condition=Ready pod/client --timeout=2m
kubectl -n walk exec client -- wget -qO /dev/null -T 5 http://example.com && echo "example.com: reachable"
kubectl -n walk exec client -- wget -qO /dev/null -T 5 http://kubernetes.io && echo "kubernetes.io: reachable"
```

## A policy with names

Two egress rules. The first allows DNS to CoreDNS **and turns on Cilium's DNS proxy** (the `dns` rule), which is how
Cilium learns which addresses a name resolved to. The second allows HTTP to whatever `example.com` resolves to:

```bash
kubectl -n walk apply -f - <<'YAML'
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata: { name: egress-by-name }
spec:
  endpointSelector: { matchLabels: { app: client } }
  egress:
  - toEndpoints:
    - matchLabels: { k8s:io.kubernetes.pod.namespace: kube-system, k8s:k8s-app: kube-dns }
    toPorts:
    - ports: [{ port: "53", protocol: ANY }]
      rules:
        dns: [{ matchPattern: "*" }]          # any name may be looked up
  - toFQDNs:
    - matchName: example.com
    toPorts: [{ ports: [{ port: "80", protocol: TCP }] }]
YAML
sleep 5
kubectl -n walk exec client -- wget -qO /dev/null -T 5 http://example.com && echo "example.com: allowed"
kubectl -n walk exec client -- wget -qO /dev/null -T 5 http://kubernetes.io || echo "kubernetes.io: blocked"
kubectl -n walk exec client -- nslookup kubernetes.io | grep -A1 '^Name'
```

`kubernetes.io` still **resolves** (the DNS rule allows any lookup) but the connection is dropped: its addresses are not
on the list. Without the `dns` rule, Cilium would never see the answers, and `toFQDNs` would allow nothing.

Every agent keeps the names it has seen for its Pods, with the addresses and the DNS TTL:

```bash
node=$(kubectl -n walk get pod client -o jsonpath='{.spec.nodeName}')
agent=$(kubectl -n kube-system get pods -l k8s-app=cilium --field-selector spec.nodeName="$node" -o name)
kubectl -n kube-system exec "$agent" -c cilium-agent -- cilium-dbg fqdn cache list | grep -E 'FQDN|example.com|kubernetes.io'
```

## Watch the lookups and the drops

Because DNS now goes through the proxy, Hubble shows each query and answer by name:

```bash
kubectl -n kube-system exec "$agent" -c cilium-agent -- hubble observe --namespace walk --protocol dns --last 6
kubectl -n kube-system exec "$agent" -c cilium-agent -- hubble observe --namespace walk --verdict DROPPED --last 3
```

The drop goes to `(world)`, Cilium's identity for everything outside the cluster, with `Policy denied`. Together the
two commands answer "which name did it look up, and which address did it fail to reach?"

## Limit the names too

`matchPattern: "*"` lets a Pod look up anything, which also lets it leak data in DNS queries. Allow only the names it
needs; other lookups are refused:

```bash
kubectl -n walk patch ciliumnetworkpolicy egress-by-name --type=json \
  -p '[{"op":"replace","path":"/spec/egress/0/toPorts/0/rules/dns","value":[{"matchName":"example.com"},{"matchPattern":"*.example.com"}]}]'
sleep 4
kubectl -n walk exec client -- nslookup example.com | grep -A1 '^Name'
kubectl -n walk exec client -- nslookup kubernetes.io || echo "lookup refused by the policy"
```

| Field | Matches |
| --- | --- |
| `matchName: example.com` | exactly that name |
| `matchPattern: "*.example.com"` | exactly one label in front (`www.example.com`); not `a.b.example.com`, not `example.com` |
| `matchPattern: "**.example.com"` | one or more labels in front (`www.example.com`, `a.b.example.com`) |
| `matchPattern: "*"` | any name |

Other egress destinations Cilium understands: `toEntities` (`world`, `cluster`, `kube-apiserver`, `host`),
`toCIDR` and `toCIDRSet` (with `except`), and `toServices`.

Check yourself:

1. Why does a `toFQDNs` rule need a `dns` rule as well?
2. A Pod can resolve `kubernetes.io` but cannot connect to it. Which part of the policy is responsible?
3. Does `matchPattern: "*.example.com"` match `example.com`?
4. Which two Hubble filters show a Pod's DNS lookups and its dropped connections?

Then practise: `./lab begin ckne-17` (egress lockdown), `./lab begin ckne-19` (a failing DNS lookup in Hubble) and
`./lab begin ckne-06` (egress gateway).

Clean up: `kubectl delete namespace walk`
